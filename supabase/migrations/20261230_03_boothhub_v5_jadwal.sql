-- Setiap menit server memeriksa batas bayar, kendala, dan fee tanpa menunggu aplikasi dibuka.
create extension if not exists pg_cron;
select cron.schedule('boothhub_v5_periksa', '* * * * *', 'select bh.periksa()');
