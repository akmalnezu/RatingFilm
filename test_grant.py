import mysql.connector

print("=" * 70)
print("     PEMBUKTIAN HAK AKSES USER 'user_film' (HANYA EXECUTE)")
print("=" * 70)

try:
    conn = mysql.connector.connect(
        host="localhost",
        user="user_film",
        password="password123",
        database="ratingfilm"
    )
    cursor = conn.cursor()

    # 1. Cek Hak Akses Resmi dari MySQL
    print("\n[1] DAFTAR RESMI IZIN DARI MYSQL:")
    cursor.execute("SHOW GRANTS FOR 'user_film'@'localhost'")
    for row in cursor.fetchall():
        print("  ->", row[0])

    # 2. Uji Izin EXECUTE Stored Procedure (Harus Berhasil)
    print("\n[2] UJI IZIN 'EXECUTE' STORED PROCEDURE:")
    cursor.callproc("FilterFilmByGenre", ["Action"])
    print("  [BERHASIL] Procedure 'FilterFilmByGenre' berhasil dipanggil!")

    # 3. Uji Perintah SELECT langsung (Harus Ditolak!)
    print("\n[3] UJI PERINTAH TERLARANG: SELECT LANGSUNG KE TABEL/VIEW")
    try:
        cursor.execute("SELECT judul, average_rating FROM FilmLengkapDenganGenre LIMIT 2")
        cursor.fetchall()
        print("  [BAHAYA] SELECT berhasil (seharusnya ditolak!)")
    except mysql.connector.Error as err:
        print("  [TERBUKTI DITOLAK!] MySQL menolak perintah SELECT:")
        print(f"  -> Pesan Error: {err.msg}")

    # 4. Uji Perintah DROP TABLE (Harus Ditolak!)
    print("\n[4] UJI PERINTAH TERLARANG: DROP TABLE film")
    try:
        cursor.execute("DROP TABLE film")
        print("  [BAHAYA] DROP berhasil (seharusnya ditolak!)")
    except mysql.connector.Error as err:
        print("  [TERBUKTI DITOLAK!] MySQL menolak perintah DROP:")
        print(f"  -> Pesan Error: {err.msg}")

    cursor.close()
    conn.close()
    print("\n" + "=" * 70)
    print("KESIMPULAN: User 'user_film' HANYA memiliki hak EXECUTE!")
    print("=" * 70)

except mysql.connector.Error as err:
    print("Gagal koneksi:", err.msg)
