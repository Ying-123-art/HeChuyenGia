:- encoding(utf8).

% mon_hoc(MaMon, TenMon, SoTinChi, SoTietMoiBuoi, HocKyDeXuat, LoaiMon)
% LoaiMon: bat_buoc | tu_chon

% --- HỌC KỲ 1 ---
mon_hoc(triet, 'Triết học Mác - Lênin', 3, 2, 1, bat_buoc).
mon_hoc(giai_tich_1, 'Giải tích 1', 3, 2, 1, bat_buoc).
mon_hoc(dai_so, 'Đại số tuyến tính', 3, 2, 1, bat_buoc).
mon_hoc(nhap_mon_lt, 'Nhập môn Lập trình', 3, 2, 1, bat_buoc).
mon_hoc(tin_hoc_cs, 'Nhập môn Công nghệ thông tin', 2, 2, 1, bat_buoc).

% --- HỌC KỲ 2 ---
mon_hoc(ktct, 'Kinh tế chính trị Mác - Lênin', 2, 2, 2, bat_buoc).
mon_hoc(giai_tich_2, 'Giải tích 2', 3, 2, 2, bat_buoc).
mon_hoc(ktlt, 'Kỹ thuật lập trình', 3, 2, 2, bat_buoc).
mon_hoc(toan_roi_rac, 'Toán rời rạc', 3, 2, 2, bat_buoc).
mon_hoc(kien_truc_mt, 'Kiến trúc máy tính', 3, 2, 2, bat_buoc).

% --- HỌC KỲ 3 ---
mon_hoc(cnxhkh, 'Chủ nghĩa xã hội khoa học', 2, 2, 3, bat_buoc).
mon_hoc(ctdl, 'Cấu trúc dữ liệu & Giải thuật', 4, 4, 3, bat_buoc).
mon_hoc(oop, 'Lập trình hướng đối tượng (OOP)', 3, 2, 3, bat_buoc).
mon_hoc(xstk, 'Xác suất thống kê', 3, 2, 3, bat_buoc).
mon_hoc(he_dieu_hanh, 'Hệ điều hành', 3, 2, 3, bat_buoc).

% --- HỌC KỲ 4 ---
mon_hoc(csdl, 'Cơ sở dữ liệu', 4, 4, 4, bat_buoc).
mon_hoc(mang_mt, 'Mạng máy tính', 3, 2, 4, bat_buoc).
mon_hoc(pttk_tt, 'Phân tích & Thiết kế thuật toán', 3, 2, 4, bat_buoc).
mon_hoc(lt_web, 'Lập trình Web', 3, 2, 4, tu_chon).
mon_hoc(toan_cho_ai, 'Toán cho Trí tuệ nhân tạo', 3, 2, 4, tu_chon).

% --- HỌC KỲ 5 ---
mon_hoc(ttnt, 'Trí tuệ nhân tạo', 3, 2, 5, bat_buoc).
mon_hoc(cnpm, 'Công nghệ phần mềm', 3, 2, 5, bat_buoc).
mon_hoc(pttk_ht, 'Phân tích & Thiết kế hệ thống', 3, 2, 5, bat_buoc).
mon_hoc(lt_di_dong, 'Phát triển ứng dụng di động', 3, 2, 5, tu_chon).

% --- HỌC KỲ 6 ---
mon_hoc(hoc_may, 'Học máy (Machine Learning)', 4, 4, 6, bat_buoc).
mon_hoc(xu_ly_anh, 'Xử lý ảnh & Thị giác máy tính', 3, 2, 6, tu_chon).
mon_hoc(an_toan_tt, 'An toàn & Bảo mật thông tin', 3, 2, 6, bat_buoc).
mon_hoc(kho_du_lieu, 'Kho dữ liệu & Khai phá dữ liệu', 3, 2, 6, tu_chon).

% --- HỌC KỲ 7 ---
mon_hoc(hoc_sau, 'Học sâu (Deep Learning)', 4, 4, 7, bat_buoc).
mon_hoc(nlp, 'Xử lý ngôn ngữ tự nhiên (NLP)', 3, 2, 7, tu_chon).
mon_hoc(do_an_cn, 'Đồ án chuyên ngành AI', 3, 2, 7, bat_buoc).
mon_hoc(thuc_tap_dn, 'Thực tập doanh nghiệp', 4, 4, 7, bat_buoc).

% --- HỌC KỲ 8 ---
mon_hoc(khoa_luan, 'Khóa luận tốt nghiệp', 10, 4, 8, bat_buoc).
mon_hoc(chuyen_de_tn, 'Chuyên đề tốt nghiệp nâng cao', 4, 4, 8, tu_chon).

% =========================================================
% QUAN HỆ MÔN TIÊN QUYẾT: tien_quyet(MonSau, MonTruoc)
% =========================================================
tien_quyet(giai_tich_2, giai_tich_1).
tien_quyet(ktlt, nhap_mon_lt).
tien_quyet(ctdl, ktlt).
tien_quyet(oop, ktlt).
tien_quyet(he_dieu_hanh, kien_truc_mt).
tien_quyet(csdl, ctdl).
tien_quyet(pttk_tt, ctdl).
tien_quyet(lt_web, oop).
tien_quyet(toan_cho_ai, dai_so).
tien_quyet(toan_cho_ai, xstk).
tien_quyet(ttnt, ctdl).
tien_quyet(cnpm, csdl).
tien_quyet(pttk_ht, csdl).
tien_quyet(lt_di_dong, oop).
tien_quyet(hoc_may, ttnt).
tien_quyet(hoc_may, xstk).
tien_quyet(xu_ly_anh, ctdl).
tien_quyet(kho_du_lieu, csdl).
tien_quyet(hoc_sau, hoc_may).
tien_quyet(nlp, hoc_may).
tien_quyet(do_an_cn, hoc_may).
tien_quyet(khoa_luan, do_an_cn).
tien_quyet(khoa_luan, thuc_tap_dn).

% =========================================================
% LỊCH MỞ LỚP: lop_mo(MaMon, MaLop, Thu, TietBD, TietKT)
% =========================================================
% Kỳ 1
lop_mo(triet, 'TRIET.01', 2, 1, 2).
lop_mo(triet, 'TRIET.02', 4, 6, 7).
lop_mo(giai_tich_1, 'GT1.01', 3, 1, 2).
lop_mo(dai_so, 'DS.01', 4, 1, 2).
lop_mo(nhap_mon_lt, 'NMLT.01', 5, 1, 2).
lop_mo(nhap_mon_lt, 'NMLT.02', 2, 6, 7).
lop_mo(tin_hoc_cs, 'THCS.01', 6, 3, 4).

% Kỳ 2
lop_mo(ktct, 'KTCT.01', 2, 3, 4).
lop_mo(giai_tich_2, 'GT2.01', 3, 3, 4).
lop_mo(ktlt, 'KTLT.01', 4, 3, 4).
lop_mo(ktlt, 'KTLT.02', 6, 6, 7).
lop_mo(toan_roi_rac, 'TRR.01', 5, 3, 4).
lop_mo(kien_truc_mt, 'KTMT.01', 6, 1, 2).

% Kỳ 3
lop_mo(cnxhkh, 'CNXH.01', 2, 1, 2).
lop_mo(ctdl, 'CTDL.01', 3, 1, 4).
lop_mo(ctdl, 'CTDL.02', 5, 6, 9).
lop_mo(oop, 'OOP.01', 4, 1, 2).
lop_mo(xstk, 'XSTK.01', 5, 1, 2).
lop_mo(he_dieu_hanh, 'HDH.01', 6, 3, 4).

% Kỳ 4
lop_mo(csdl, 'CSDL.01', 2, 1, 4).
lop_mo(csdl, 'CSDL.02', 4, 6, 9).
lop_mo(mang_mt, 'MMT.01', 3, 1, 2).
lop_mo(pttk_tt, 'PTTK.01', 5, 1, 2).
lop_mo(lt_web, 'WEB.01', 6, 1, 2).
lop_mo(toan_cho_ai, 'TCAI.01', 7, 1, 2).

% Kỳ 5
lop_mo(ttnt, 'TTNT.01', 2, 3, 4).
lop_mo(cnpm, 'CNPM.01', 3, 3, 4).
lop_mo(pttk_ht, 'PTHT.01', 4, 3, 4).
lop_mo(lt_di_dong, 'LTDD.01', 6, 6, 7).

% Kỳ 6
lop_mo(hoc_may, 'HM.01', 2, 6, 9).
lop_mo(hoc_may, 'HM.02', 5, 1, 4).
lop_mo(xu_ly_anh, 'XLA.01', 3, 6, 7).
lop_mo(an_toan_tt, 'ATTT.01', 4, 1, 2).
lop_mo(kho_du_lieu, 'KDL.01', 6, 1, 2).

% Kỳ 7
lop_mo(hoc_sau, 'DL.01', 3, 1, 4).
lop_mo(nlp, 'NLP.01', 5, 3, 4).
lop_mo(do_an_cn, 'DACN.01', 6, 3, 4).
lop_mo(thuc_tap_dn, 'TTDN.01', 7, 1, 4).

% Kỳ 8
lop_mo(khoa_luan, 'KLTN.01', 2, 1, 4).
lop_mo(chuyen_de_tn, 'CDTN.01', 4, 1, 4).