:- encoding(utf8).
:- dynamic fact_user/2.
:- dynamic tiet_ban/2.
:- dynamic user_mon_no/1.
:- dynamic da_hoi_mon_no/0.

% Quy định tín chỉ chung: Tối thiểu 14 TC, Tối đa 25 TC
tin_chi_toi_thieu(14).
tin_chi_toi_da(25).

reset_memory :-
    retractall(fact_user(_, _)),
    retractall(tiet_ban(_, _)),
    retractall(user_mon_no(_)),
    retractall(da_hoi_mon_no).

assert_answer(Key, Value) :-
    retractall(fact_user(Key, _)),
    assertz(fact_user(Key, Value)).

% Cập nhật danh sách môn nợ & Belief Revision nếu người dùng xác nhận không nợ môn nào
assert_mon_no_list(MonList) :-
    retractall(user_mon_no(_)),
    retractall(da_hoi_mon_no),
    assertz(da_hoi_mon_no),
    (
        member(khong_no, MonList) ->
            retractall(fact_user(muc_tieu, _)),
            assertz(fact_user(muc_tieu, dung_tien_do))
        ;
            forall(
                (member(OptAtom, MonList), atom_concat('no_', Mon, OptAtom)),
                assertz(user_mon_no(Mon))
            )
    ).

% Thu hồi mục tiêu học tập để người dùng chọn lại (Non-monotonic Fact Retraction)
retract_muc_tieu :-
    retractall(fact_user(muc_tieu, _)),
    retractall(user_mon_no(_)),
    retractall(da_hoi_mon_no).

set_tiet_ban(Thu, Tiet) :-
    (tiet_ban(Thu, Tiet) -> true ; assertz(tiet_ban(Thu, Tiet))).

% Chuyển đổi atom hk_1..hk_8 thành số nguyên 1..8
hoc_ky_hien_tai(HK) :-
    fact_user(hoc_ky, Atom),
    sub_atom(Atom, 3, 1, 0, NumAtom),
    atom_number(NumAtom, HK).

% =========================================================
% 1. CÂY QUYẾT ĐỊNH RẼ NHÁNH ĐỘNG THEO 8 HỌC KỲ
% =========================================================

% Câu 1 (Root): Chọn học kỳ 1 -> 8
next_question(hoc_ky, 'Bạn đang chuẩn bị đăng ký môn học cho Học kỳ mấy?', ['hk_1', 'hk_2', 'hk_3', 'hk_4', 'hk_5', 'hk_6', 'hk_7', 'hk_8']) :-
    \+ fact_user(hoc_ky, _), !.

% Câu 2: Mức GPA tích lũy (Từ Kỳ 2 trở đi)
next_question(muc_gpa, 'Điểm trung bình tích lũy (GPA) hiện tại của bạn ở mức nào?', ['duoi_2', 'tu_2_den_2_5', 'tren_2_5']) :-
    hoc_ky_hien_tai(HK), HK > 1,
    \+ fact_user(muc_gpa, _), !.

% Câu 3: Mục tiêu học tập
next_question(muc_tieu, 'Mục tiêu chính của bạn trong học kỳ này là gì?', ['dung_tien_do', 'hoc_vuot']) :-
    hoc_ky_hien_tai(1),
    \+ fact_user(muc_tieu, _), !.

next_question(muc_tieu, 'Mục tiêu chính của bạn trong học kỳ này là gì?', ['dung_tien_do', 'hoc_vuot', 'cai_thien_gpa', 'hoc_lai_no']) :-
    hoc_ky_hien_tai(HK), HK > 1,
    \+ fact_user(muc_tieu, _), !.

% Rẽ nhánh nếu chọn Học lại môn nợ -> Hiển thị TẤT CẢ các môn thuộc kỳ < HK hiện tại (chọn nhiều môn)
next_question(mon_no, 'Bạn đang nợ (rớt) những môn học nào ở các học kỳ trước? (Có thể chọn nhiều môn)', Options) :-
    fact_user(muc_tieu, hoc_lai_no),
    \+ da_hoi_mon_no,
    hoc_ky_hien_tai(HK),
    findall(
        OptAtom,
        (
            mon_hoc(Mon, _, _, _, KyDX, _),
            KyDX < HK,
            atom_concat('no_', Mon, OptAtom)
        ),
        RawOpts
    ),
    sort(RawOpts, UniqueOpts),
    append(UniqueOpts, ['khong_no'], Options), !.

% Rẽ nhánh nếu chọn Cải thiện GPA -> Chỉ lấy các môn thuộc kỳ < HK hiện tại
next_question(mon_cai_thien, 'Bạn muốn đăng ký học cải thiện điểm môn nào đã học ở các học kỳ trước?', Options) :-
    fact_user(muc_tieu, cai_thien_gpa),
    \+ fact_user(mon_cai_thien, _),
    hoc_ky_hien_tai(HK),
    findall(
        OptAtom,
        (
            mon_hoc(Mon, _, _, _, KyDX, _),
            KyDX < HK,
            \+ dang_no_mon(Mon),
            atom_concat('ct_', Mon, OptAtom)
        ),
        RawOpts
    ),
    sort(RawOpts, UniqueOpts),
    append(UniqueOpts, ['khong_ct'], Options), !.

% Nhánh Kỳ 2: Kiểm tra tiên quyết Nhập môn Lập trình (nếu chưa hỏi danh sách môn nợ)
next_question(qua_nmlt, 'Bạn đã hoàn thành môn Nhập môn Lập trình (Kỳ 1) chưa?', ['roi', 'chua']) :-
    hoc_ky_hien_tai(2),
    \+ da_hoi_mon_no,
    \+ fact_user(qua_nmlt, _), !.

% Nhánh Kỳ 4 -> Kỳ 6: Kiểm tra nút thắt cổ chai CTDL&GT (nếu chưa hỏi danh sách môn nợ)
next_question(qua_ctdl, 'Bạn đã hoàn thành môn Cấu trúc dữ liệu & Giải thuật chưa?', ['roi', 'chua']) :-
    hoc_ky_hien_tai(HK), HK >= 4, HK =< 6,
    \+ da_hoi_mon_no,
    \+ fact_user(qua_ctdl, _), !.

% Nhánh Kỳ 6 -> Kỳ 7: Kiểm tra XSTK (nếu chưa hỏi danh sách môn nợ)
next_question(qua_xstk, 'Bạn đã qua môn Xác suất thống kê chưa?', ['roi', 'chua']) :-
    hoc_ky_hien_tai(HK), HK >= 6, HK =< 7,
    \+ da_hoi_mon_no,
    \+ fact_user(qua_xstk, _), !.

% Nhánh Kỳ 8: Kiểm tra điều kiện làm Khóa luận tốt nghiệp
next_question(du_dk_kltn, 'Bạn đã hoàn thành cả Đồ án chuyên ngành AI và Thực tập doanh nghiệp ở Kỳ 7 chưa?', ['roi', 'chua']) :-
    hoc_ky_hien_tai(8),
    \+ fact_user(du_dk_kltn, _), !.

next_question(done, 'Hoàn tất phỏng vấn 8 học kỳ! Đang suy diễn lộ trình...', []) :- !.

% =========================================================
% 2. TRẠNG THÁI MÔN ĐÃ QUA, MÔN NỢ & CẢI THIỆN (TỰ ĐỘNG)
% =========================================================

dang_no_mon(Mon) :-
    user_mon_no(Mon).

can_cai_thien(Mon) :-
    fact_user(mon_cai_thien, OptAtom),
    OptAtom \= khong_ct,
    atom_concat('ct_', Mon, OptAtom).

% Các môn thuộc kỳ < HK hiện tại được xem là đã hoàn thành,
% TRỪ KHI người dùng khai báo đang nợ hoặc chưa qua ở câu hỏi rẽ nhánh.
da_hoan_thanh(Mon) :-
    hoc_ky_hien_tai(HK),
    mon_hoc(Mon, _, _, _, KyDX, _),
    KyDX < HK,
    \+ dang_no_mon(Mon),
    \+ chua_qua_theo_hoi_thoai(Mon).

chua_qua_theo_hoi_thoai(nhap_mon_lt) :- fact_user(qua_nmlt, chua).
chua_qua_theo_hoi_thoai(ctdl)        :- fact_user(qua_ctdl, chua).
chua_qua_theo_hoi_thoai(xstk)        :- fact_user(qua_xstk, chua).
chua_qua_theo_hoi_thoai(do_an_cn)    :- fact_user(du_dk_kltn, chua).
chua_qua_theo_hoi_thoai(thuc_tap_dn) :- fact_user(du_dk_kltn, chua).

du_tien_quyet(Mon) :-
    forall(tien_quyet(Mon, Truoc), da_hoan_thanh(Truoc)).

% =========================================================
% 3. XẾP HẠNG ƯU TIÊN (PRIORITY 1 -> 4)
% =========================================================

ung_vien_hop_le(Priority, Mon, TenMon, TC, SoTiet, LyDo) :-
    hoc_ky_hien_tai(HK),
    mon_hoc(Mon, TenMon, TC, SoTiet, KyDX, LoaiMon),
    (
        dang_no_mon(Mon), du_tien_quyet(Mon) ->
            Priority = 1,
            LyDo = 'Luật R01 [Ưu tiên 1 - Học lại]: Môn đang nợ (đã đủ tiên quyết) cần hoàn thành gấp để mở khóa môn kỳ sau.'
    ;
        chua_qua_theo_hoi_thoai(Mon), KyDX < HK, du_tien_quyet(Mon) ->
            Priority = 1,
            LyDo = 'Luật R01B [Ưu tiên 1 - Học bù]: Môn tiên quyết kỳ trước chưa qua, cần học ngay.'
    ;
        can_cai_thien(Mon), da_hoan_thanh(Mon) ->
            Priority = 3,
            LyDo = 'Luật R04 [Ưu tiên 3 - Cải thiện GPA]: Học lại để nâng điểm tích lũy theo mục tiêu.'
    ;
        \+ da_hoan_thanh(Mon), \+ dang_no_mon(Mon), du_tien_quyet(Mon),
        xep_loai_theo_ky(HK, KyDX, LoaiMon, Priority, LyDo)
    ).

% Môn bắt buộc đúng học kỳ hiện tại
xep_loai_theo_ky(HK, HK, bat_buoc, 2, LyDo) :-
    format(atom(LyDo), 'Luật R02 [Ưu tiên 2 - Bắt buộc Kỳ ~w]: Đúng tiến độ chương trình đào tạo và đủ tiên quyết.', [HK]), !.

% Môn tự chọn đúng học kỳ hiện tại
xep_loai_theo_ky(HK, HK, tu_chon, 4, LyDo) :-
    format(atom(LyDo), 'Luật R05 [Ưu tiên 4 - Tự chọn Kỳ ~w]: Môn tự chọn hợp lệ nếu còn dư quỹ tín chỉ.', [HK]), !.

% Môn học vượt của học kỳ kế tiếp (HK + 1) nếu sinh viên chọn mục tiêu học vượt
xep_loai_theo_ky(HK, KyDX, _, 4, LyDo) :-
    fact_user(muc_tieu, hoc_vuot),
    NextHK is HK + 1,
    KyDX =:= NextHK,
    format(atom(LyDo), 'Luật R06 [Ưu tiên 4 - Học vượt Kỳ ~w]: Đã thỏa mãn tiên quyết để đăng ký học vượt sớm.', [NextHK]), !.

% =========================================================
% 4. GHÉP LỚP KHÔNG TRÙNG TIẾT & PHÂN 3 NHÓM
% =========================================================

bi_trung_lich_ban(Thu, TietBD, TietKT) :-
    between(TietBD, TietKT, T),
    tiet_ban(Thu, T), !.

bi_trung_lop_da_chon(Thu, TietBD, TietKT, LichDaChon) :-
    member(slot(Thu, S2, E2), LichDaChon),
    TietBD =< E2,
    S2 =< TietKT, !.

phan_loai_ket_qua(NhomNenDK, NhomCoTheDK, MinTC, MaxTC, TongTC) :-
    tin_chi_toi_thieu(MinTC),
    tin_chi_toi_da(MaxTC),
    findall(prio(P, Mon, Ten, TC, SoTiet, LyDo), ung_vien_hop_le(P, Mon, Ten, TC, SoTiet, LyDo), RawList),
    sort(RawList, SortedList),
    chon_lop_chinh_thuc(SortedList, MaxTC, 0, [], [], NhomNenDK, TongTC),
    findall(
        opt(Mon, Ten, TC, SoTiet, LyDo),
        (
            member(prio(_, Mon, Ten, TC, SoTiet, LyDo), SortedList),
            \+ member(item(Mon, _, _, _, _, _, _, _, _), NhomNenDK),
            lop_mo(Mon, _, Thu, BD, KT),
            \+ bi_trung_lich_ban(Thu, BD, KT)
        ),
        CoTheRaw
    ),
    sort(CoTheRaw, NhomCoTheDK), !.

chon_lop_chinh_thuc([], _, CurrTC, _, Acc, Acc, CurrTC).
chon_lop_chinh_thuc([prio(_, Mon, Ten, TC, SoTiet, LyDo)|Rest], MaxTC, CurrTC, LichDaChon, Acc, KetQua, FinalTC) :-
    NewTC is CurrTC + TC,
    NewTC =< MaxTC,
    lop_mo(Mon, MaLop, Thu, TietBD, TietKT),
    \+ bi_trung_lich_ban(Thu, TietBD, TietKT),
    \+ bi_trung_lop_da_chon(Thu, TietBD, TietKT, LichDaChon), !,
    Item = item(Mon, Ten, TC, SoTiet, MaLop, Thu, TietBD, TietKT, LyDo),
    chon_lop_chinh_thuc(Rest, MaxTC, NewTC, [slot(Thu, TietBD, TietKT)|LichDaChon], [Item|Acc], KetQua, FinalTC).
chon_lop_chinh_thuc([_|Rest], MaxTC, CurrentTC, LichDaChon, Acc, KetQua, FinalTC) :-
    chon_lop_chinh_thuc(Rest, MaxTC, CurrentTC, LichDaChon, Acc, KetQua, FinalTC).

% =========================================================
% 5. CẢNH BÁO HỌC VỤ & GIẢI THÍCH TỪ CHỐI (WHY-NOT)
% =========================================================

sinh_canh_bao(TongTC, DanhSachCanhBao) :-
    findall(Msg, luat_canh_bao(TongTC, Msg), DanhSachCanhBao).

luat_canh_bao(TongTC, Msg) :-
    tin_chi_toi_thieu(MinTC),
    TongTC < MinTC,
    \+ hoc_ky_hien_tai(8),
    format(atom(Msg), 'Cảnh báo thiếu tín chỉ (Luật W01): Tổng tín chỉ xếp được (~w TC) chưa đạt mức tối thiểu ~w TC/học kỳ. Hãy giảm bớt tiết bận hoặc đăng ký thêm môn ở Nhóm 2.', [TongTC, MinTC]).

luat_canh_bao(_, 'Cảnh báo tiến độ (Luật W02): Bạn đang nợ học phần từ các kỳ trước. Các môn nợ đủ điều kiện đã được đẩy lên Ưu tiên số 1.') :-
    dang_no_mon(_).

luat_canh_bao(_, 'Cảnh báo nút thắt (Luật W03): Chưa hoàn thành Cấu trúc dữ liệu & Giải thuật — nhiều môn chuyên ngành bị khóa.') :-
    fact_user(qua_ctdl, chua).

luat_canh_bao(_, 'Cảnh báo tốt nghiệp (Luật W04): Chưa đủ điều kiện làm Khóa luận tốt nghiệp (10 TC) do thiếu Đồ án chuyên ngành hoặc Thực tập doanh nghiệp.') :-
    hoc_ky_hien_tai(8),
    fact_user(du_dk_kltn, chua).

giai_thich_tu_choi(Mon, LyDoTuChoi) :-
    hoc_ky_hien_tai(HK),
    mon_hoc(Mon, _, _, SoTiet, KyDX, _),
    NextHK is HK + 1,
    KyDX =< NextHK,
    (
        da_hoan_thanh(Mon), \+ can_cai_thien(Mon) ->
            LyDoTuChoi = 'Đã hoàn thành ở các học kỳ trước.'
    ;
        tien_quyet(Mon, Truoc), \+ da_hoan_thanh(Truoc) ->
            mon_hoc(Truoc, TenTruoc, _, _, _, _),
            format(atom(LyDoTuChoi), 'Không đủ điều kiện: Chưa hoàn thành môn tiên quyết "~w".', [TenTruoc])
    ;
        ung_vien_hop_le(_, Mon, _, _, _, _),
        forall(lop_mo(Mon, _, Thu, BD, KT), bi_trung_lich_ban(Thu, BD, KT)) ->
            format(atom(LyDoTuChoi), 'Trùng lịch bận: Tất cả lớp mở (~w tiết/buổi) đều đè vào ô bôi đỏ.', [SoTiet])
    ;
        KyDX =:= NextHK, \+ fact_user(muc_tieu, hoc_vuot) ->
            format(atom(LyDoTuChoi), 'Môn thuộc lộ trình Học kỳ ~w (bạn không chọn mục tiêu học vượt).', [NextHK])
    ;
        LyDoTuChoi = 'Bị loại do trùng giờ với môn có độ ưu tiên cao hơn hoặc chạm trần tín chỉ.'
    ), !.