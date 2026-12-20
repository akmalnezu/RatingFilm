-- =============================================================================
-- 00_Schema.sql
-- Berisi struktur seluruh tabel database 'ratingfilm' (DDL) beserta relasi
-- foreign key, constraint NOT NULL/UNIQUE, dan data awal (seed data).
-- =============================================================================

-- Tabel user: menyimpan data akun pengguna biasa (pemberi rating, review, watchlist)
create table user (
	id int primary key auto_increment,
	username varchar(50) not null unique,
	email varchar(100) not null unique,
	password varchar(100) not null,
	create_at datetime default CURRENT_TIMESTAMP(),
	update_at datetime default CURRENT_TIMESTAMP() on update CURRENT_TIMESTAMP()
);

-- Tabel admin: menyimpan data akun administrator yang mengelola katalog film
create table admin (
	id int primary key auto_increment,
	username varchar(50) not null unique,
	password varchar(100) not null,
	create_at datetime default CURRENT_TIMESTAMP()
);

-- Hapus tabel film jika sudah ada sebelumnya agar tidak bentrok saat dibuat ulang
drop table if exists film;

-- Tabel film: menyimpan data master katalog film beserta rating rata-rata otomatis
create table film (
	id int primary key auto_increment,
	admin_id int not null,
	judul varchar(100) not null unique,
	sutradara varchar(100) not null,
	pemeran varchar(100) not null,
	tahun_rilis int not null,
	sinopsis varchar(500) not null,
	rating decimal(3,1) default 0.0,
	create_at datetime default CURRENT_TIMESTAMP(),
	update_at datetime default CURRENT_TIMESTAMP() on update CURRENT_TIMESTAMP(),
	deleted_at datetime default null,
	foreign key (admin_id) references admin(id)
);

-- Tabel genre: menyimpan daftar master kategori genre film (unik/tidak boleh kembar)
create table genre (
	id int primary key auto_increment,
	nama_genre varchar(50) not null unique
);

-- Tabel film_genre: tabel penghubung (many-to-many) antara film dan genre
create table film_genre (
    film_id int not null,
    genre_id int not null,
    primary key (film_id, genre_id),
    foreign key (film_id) references film(id) on delete cascade,
    foreign key (genre_id) references genre(id) on delete cascade
);

-- Tabel rating: menyimpan nilai rating (skala 1-10) yang diberikan user pada suatu film
create table rating (
	id int primary key auto_increment,
	user_id int not null,
	film_id int not null,
	nilai int not null check (nilai >= 1 and nilai <= 10),
	create_at datetime default CURRENT_TIMESTAMP(),
	update_at datetime default CURRENT_TIMESTAMP() on update CURRENT_TIMESTAMP(),
	foreign key (user_id) references user(id),
	foreign key (film_id) references film(id)
);

-- Tabel review: menyimpan teks ulasan/komentar user terhadap suatu film
create table review (
	id int primary key auto_increment,
	user_id int not null,
	film_id int not null,
	isi_review varchar(250) not null,
	create_at datetime default CURRENT_TIMESTAMP(),
	update_at datetime default CURRENT_TIMESTAMP() on update CURRENT_TIMESTAMP(),
	foreign key (user_id) references user(id),
	foreign key (film_id) references film(id)
);

-- Tabel watchlist: menyimpan daftar film yang ingin ditonton oleh user
create table watchlist (
	id int primary key auto_increment,
	user_id int not null,
	film_id int not null,
	create_at datetime default CURRENT_TIMESTAMP(),
	foreign key (user_id) references user(id),
	foreign key (film_id) references film(id)
);

-- =============================================================================
-- DATA AWAL (SEED DATA) UNTUK PENGUJIAN — KONSISTEN DENGAN FOREIGN KEY
-- =============================================================================

-- Data awal user
insert into user (username, email, password) values
('Ariel', 'ariel@gmail.com', 'ariel123'),
('Bani', 'bani@gmail.com', 'bani123'),
('Ferdi', 'ferdi@gmail.com', 'ferdi123');

-- Data awal admin
insert into admin (username, password) values
('admin1', 'admin1123'),
('admin2', 'admin2134');

-- 1. Masukkan data awal film (ID 1, 2, dan 3 agar cocok dengan rating/review/watchlist)
insert into film (admin_id, judul, sutradara, pemeran, tahun_rilis, sinopsis) values
(1, 'Spider-Man: No Way Home', 'Jon Watts', 'Tom Holland', 2021, 'Identitas Spider-Man terungkap, dan ia meminta bantuan Doctor Strange untuk memulihkan rahasianya.'),
(1, 'Inception', 'Christopher Nolan', 'Leonardo DiCaprio', 2010, 'Seorang pencuri profesional menyusup ke dalam mimpi untuk menanamkan sebuah ide di alam bawah sadar.'),
(2, 'Laskar Pelangi', 'Riri Riza', 'Cut Mini, Ikranagara', 2008, 'Kisah inspiratif sepuluh anak di Belitung yang berjuang mengejar pendidikan di tengah keterbatasan.');

-- 2. Masukkan master genre ke database
insert into genre (nama_genre) values 
('Action'),    -- Genre ID 1
('Adventure'), -- Genre ID 2
('Sci-Fi'),    -- Genre ID 3
('Drama');     -- Genre ID 4

-- 3. Hubungkan Film dengan Genrenya di tabel film_genre
insert into film_genre (film_id, genre_id) values 
(1, 1), (1, 2), (1, 3), -- Spider-Man: Action, Adventure, Sci-Fi
(2, 1), (2, 3),         -- Inception: Action, Sci-Fi
(3, 4);                 -- Laskar Pelangi: Drama

-- Data awal rating
insert into rating (user_id, film_id, nilai) values
(2, 1, 7),
(1, 1, 9),
(1, 2, 8),
(2, 3, 10),
(3, 1, 9);

-- Data awal review
insert into review (user_id, film_id, isi_review) values 
(1, 1, 'Seru banget, efek visualnya juara dan ceritanya mindblowing!'),
(2, 3, 'Film Indonesia terbaik yang sangat menyentuh hati dan inspiratif.'),
(3, 1, 'Agak pusing di awal, tapi endingnya keren.');

-- Data awal watchlist
insert into watchlist (user_id, film_id) values 
(1, 3), 
(2, 1), 
(3, 2);
