-- Jalankan di Supabase > SQL Editor
create extension if not exists "uuid-ossp";

create table public.users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  nama varchar(100) not null default '',
  email varchar(150),
  role varchar(15) not null default 'customer' check (role in ('customer','admin')),
  device_id varchar(255),
  created_at timestamptz default now()
);
create table public.studios (
  studio_id uuid primary key default uuid_generate_v4(),
  nama_studio varchar(100) not null, alamat text, deskripsi text, foto_studio text,
  status varchar(15) not null default 'active' check (status in ('active','inactive'))
);
create table public.packages (
  package_id uuid primary key default uuid_generate_v4(),
  studio_id uuid not null references public.studios on delete cascade,
  nama_paket varchar(100) not null, durasi int not null, harga numeric(12,2) not null,
  kuota_foto int not null, harga_foto_tambahan numeric(12,2) not null, benefit text
);
create table public.bookings (
  booking_id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references public.users,
  studio_id uuid not null references public.studios,
  package_id uuid not null references public.packages,
  jumlah_orang int not null, tanggal date not null, waktu time not null,
  total_harga numeric(12,2) not null,
  status_booking varchar(20) not null default 'pending'
    check (status_booking in ('pending','confirmed','completed','cancelled'))
);
-- cegah double booking pada slot yang sama
create unique index uniq_slot on public.bookings(studio_id, tanggal, waktu) where status_booking <> 'cancelled';

create table public.payments (
  payment_id uuid primary key default uuid_generate_v4(),
  booking_id uuid not null references public.bookings on delete cascade,
  type varchar(15) not null check (type in ('dp','pelunasan')),
  amount numeric(12,2) not null, method varchar(30), proof_url text,
  status varchar(15) not null default 'pending' check (status in ('pending','verified','rejected')),
  verified_by uuid references public.users, paid_at timestamptz default now()
);
create table public.photos (
  photo_id uuid primary key default uuid_generate_v4(),
  booking_id uuid not null references public.bookings on delete cascade,
  file_url text not null, uploaded_at timestamptz default now(), expired_at timestamptz not null,
  status varchar(15) not null default 'active' check (status in ('active','expired'))
);
create table public.photo_selections (
  selection_id uuid primary key default uuid_generate_v4(),
  booking_id uuid not null references public.bookings on delete cascade,
  photo_id uuid not null references public.photos on delete cascade,
  type varchar(15) not null check (type in ('gratis','tambahan')),
  amount numeric(12,2) default 0, selected_at timestamptz default now()
);
create table public.schedules (
  schedule_id uuid primary key default uuid_generate_v4(),
  studio_id uuid not null references public.studios on delete cascade,
  tanggal date, waktu_mulai time, waktu_selesai time,
  status varchar(15) default 'tersedia' check (status in ('tersedia','dibooking'))
);

-- Buat profil otomatis saat register (password disimpan Supabase Auth, bukan di tabel)
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.users(user_id, nama, email, role)
  values (new.id, coalesce(new.raw_user_meta_data->>'nama',''), new.email, 'customer');
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

create or replace function public.is_admin() returns boolean
language sql security definer set search_path = public stable as $$
  select exists(select 1 from public.users where user_id = auth.uid() and role = 'admin');
$$;
create or replace function public.owns_booking(b uuid) returns boolean
language sql security definer set search_path = public stable as $$
  select exists(select 1 from public.bookings where booking_id = b and user_id = auth.uid());
$$;

-- ===== RLS =====
alter table public.users enable row level security;
alter table public.studios enable row level security;
alter table public.packages enable row level security;
alter table public.bookings enable row level security;
alter table public.payments enable row level security;
alter table public.photos enable row level security;
alter table public.photo_selections enable row level security;
alter table public.schedules enable row level security;

-- customer hanya boleh mengubah device_id miliknya (role tidak bisa dinaikkan sendiri)
revoke update on public.users from authenticated;
grant update(device_id) on public.users to authenticated;
create policy users_select on public.users for select using (user_id = auth.uid() or public.is_admin());
create policy users_update on public.users for update using (user_id = auth.uid());

create policy studios_read on public.studios for select using (true);
create policy studios_admin on public.studios for all using (public.is_admin()) with check (public.is_admin());
create policy packages_read on public.packages for select using (true);
create policy packages_admin on public.packages for all using (public.is_admin()) with check (public.is_admin());
create policy schedules_read on public.schedules for select using (true);
create policy schedules_admin on public.schedules for all using (public.is_admin()) with check (public.is_admin());

-- jadwal terpakai harus terlihat semua user (hanya kolom waktu) -> via function
create or replace function public.booked_slots(p_studio uuid, p_tanggal date)
returns table(waktu time) language sql security definer set search_path = public stable as $$
  select waktu from bookings where studio_id = p_studio and tanggal = p_tanggal and status_booking <> 'cancelled';
$$;

create policy bookings_select on public.bookings for select using (user_id = auth.uid() or public.is_admin());
create policy bookings_insert on public.bookings for insert with check (user_id = auth.uid());
create policy bookings_admin_upd on public.bookings for update using (public.is_admin());

create policy pay_select on public.payments for select using (public.owns_booking(booking_id) or public.is_admin());
create policy pay_insert on public.payments for insert with check (public.owns_booking(booking_id) and status = 'pending');
create policy pay_admin_upd on public.payments for update using (public.is_admin());

create policy photos_select on public.photos for select using (public.owns_booking(booking_id) or public.is_admin());
create policy photos_admin on public.photos for all using (public.is_admin()) with check (public.is_admin());

create policy sel_select on public.photo_selections for select using (public.owns_booking(booking_id) or public.is_admin());
create policy sel_insert on public.photo_selections for insert with check (public.owns_booking(booking_id));
create policy sel_delete on public.photo_selections for delete using (public.owns_booking(booking_id));

-- ===== STORAGE =====
insert into storage.buckets(id,name,public) values
  ('photos','photos',false), ('payment-proofs','payment-proofs',false), ('studio-images','studio-images',true)
on conflict do nothing;

-- foto hasil sesi: path = {booking_id}/{file}; hanya pemilik booking / admin yang bisa baca
create policy photos_read on storage.objects for select using (
  bucket_id = 'photos' and (public.is_admin() or public.owns_booking(((storage.foldername(name))[1])::uuid)));
create policy photos_write on storage.objects for insert with check (bucket_id = 'photos' and public.is_admin());
create policy photos_del on storage.objects for delete using (bucket_id = 'photos' and public.is_admin());

create policy proofs_read on storage.objects for select using (
  bucket_id = 'payment-proofs' and (public.is_admin() or public.owns_booking(((storage.foldername(name))[1])::uuid)));
create policy proofs_write on storage.objects for insert with check (
  bucket_id = 'payment-proofs' and public.owns_booking(((storage.foldername(name))[1])::uuid));

create policy studio_img_read on storage.objects for select using (bucket_id = 'studio-images');
create policy studio_img_write on storage.objects for insert with check (bucket_id = 'studio-images' and public.is_admin());

-- Jadikan akun admin (setelah register lewat aplikasi):
-- update public.users set role='admin' where email='admin@email.com';
