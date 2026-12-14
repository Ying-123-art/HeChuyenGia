import os
from flask import Flask, request, jsonify
from flask_cors import CORS
from pyswip import Prolog

app = Flask(__name__)
CORS(app)

prolog = Prolog()
BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
kb_path = os.path.join(BASE_DIR, "prolog_core", "knowledge_base.pl").replace("\\", "/")
ie_path = os.path.join(BASE_DIR, "prolog_core", "inference_engine.pl").replace("\\", "/")

prolog.consult(kb_path)
prolog.consult(ie_path)

LABELS = {
    "hk_1": "Học kỳ 1 (Năm 1 - Kỳ I)",
    "hk_2": "Học kỳ 2 (Năm 1 - Kỳ II)",
    "hk_3": "Học kỳ 3 (Năm 2 - Kỳ I)",
    "hk_4": "Học kỳ 4 (Năm 2 - Kỳ II)",
    "hk_5": "Học kỳ 5 (Năm 3 - Kỳ I)",
    "hk_6": "Học kỳ 6 (Năm 3 - Kỳ II)",
    "hk_7": "Học kỳ 7 (Năm 4 - Kỳ I)",
    "hk_8": "Học kỳ 8 (Năm 4 - Kỳ II / Tốt nghiệp)",
    "roi": "Đã qua",
    "chua": "Chưa qua",
    "duoi_2": "Dưới 2.0 (Cảnh báo học vụ - Tối đa 14 TC)",
    "tu_2_den_2_5": "Từ 2.0 đến 2.5 (Tối đa 18 TC)",
    "tren_2_5": "Trên 2.5 (Tối đa 22 TC)",
    "dung_tien_do": "Học đúng tiến độ tốt nghiệp",
    "hoc_vuot": "Học vượt tín chỉ (Đăng ký thêm môn kỳ kế tiếp)",
    "cai_thien_gpa": "Học cải thiện GPA",
    "hoc_lai_no": "Ưu tiên học lại môn nợ",
    "no_nmlt": "Nợ môn Nhập môn Lập trình (Kỳ 1)",
    "no_ktlt": "Nợ môn Kỹ thuật lập trình (Kỳ 2)",
    "no_ctdl": "Nợ môn Cấu trúc dữ liệu & Giải thuật (Kỳ 3)",
    "no_xstk": "Nợ môn Xác suất thống kê (Kỳ 3)",
    "khong_no": "Không nợ môn nào trong danh sách",
    "ct_giai_tich_1": "Cải thiện môn Giải tích 1",
    "ct_dai_so": "Cải thiện môn Đại số tuyến tính",
    "ct_oop": "Cải thiện môn Lập trình hướng đối tượng (OOP)",
    "khong_ct": "Không chọn môn cải thiện"
}

@app.route("/api/start", methods=["POST"])
def start_session():
    list(prolog.query("reset_memory"))
    return get_next_step()

@app.route("/api/answer", methods=["POST"])
def submit_answer():
    data = request.json
    key = data.get("key")
    value = data.get("value")
    busy_slots = data.get("busy_slots", [])

    if key and value:
        list(prolog.query(f"assert_answer({key}, {value})"))

    list(prolog.query("retractall(tiet_ban(_, _))"))
    for slot in busy_slots:
        thu = int(slot["thu"])
        tiet = int(slot["tiet"])
        list(prolog.query(f"set_tiet_ban({thu}, {tiet})"))

    return get_next_step()

def parse_term_args(term_str):
    inner = term_str[term_str.find("(")+1 : term_str.rfind(")")]
    return [p.strip().strip("'") for p in inner.split(",")]

def get_next_step():
    q_res = list(prolog.query("next_question(Key, Text, Options)"))[0]
    key = str(q_res["Key"])
    text = str(q_res["Text"])
    options = [{"value": str(opt), "label": LABELS.get(str(opt), str(opt))} for opt in q_res["Options"]]

    if key != "done":
        return jsonify({"status": "asking", "key": key, "question": text, "options": options})

    res = list(prolog.query("phan_loai_ket_qua(NhomNenDK, NhomCoTheDK, MaxTC, TongTC)"))[0]
    max_tc = int(res["MaxTC"])
    tong_tc = int(res["TongTC"])

    recommended = []
    for item in res["NhomNenDK"]:
        parts = parse_term_args(str(item))
        recommended.append({
            "ma_mon": parts[0],
            "ten_mon": parts[1],
            "tin_chi": int(parts[2]),
            "so_tiet": int(parts[3]),
            "ma_lop": parts[4],
            "thu": int(parts[5]),
            "tiet_bd": int(parts[6]),
            "tiet_kt": int(parts[7]),
            "ly_do": ",".join(parts[8:]).strip("'")
        })
    recommended.reverse()

    optional = []
    for opt in res["NhomCoTheDK"]:
        parts = parse_term_args(str(opt))
        optional.append({
            "ma_mon": parts[0],
            "ten_mon": parts[1],
            "tin_chi": int(parts[2]),
            "so_tiet": int(parts[3]),
            "ly_do": ",".join(parts[4:]).strip("'")
        })

    included_codes = {m["ma_mon"] for m in recommended} | {m["ma_mon"] for m in optional}
    all_mons = list(prolog.query("mon_hoc(Ma, Ten, TC, SoTiet, KyDX, _)"))
    rejected = []
    for m in all_mons:
        ma = str(m["Ma"])
        if ma not in included_codes:
            reason_res = list(prolog.query(f"giai_thich_tu_choi({ma}, LyDo)"))
            if reason_res:
                rejected.append({
                    "ma_mon": ma,
                    "ten_mon": f"{m['Ten']} (Kỳ {m['KyDX']} - {m['TC']} TC)",
                    "ly_do": str(reason_res[0]["LyDo"])
                })

    warn_res = list(prolog.query("sinh_canh_bao(DanhSachCanhBao)"))[0]
    warnings = [str(w) for w in warn_res["DanhSachCanhBao"]]

    return jsonify({
        "status": "completed",
        "max_tc": max_tc,
        "tong_tc": tong_tc,
        "warnings": warnings,
        "recommended": recommended,
        "optional": optional,
        "rejected": rejected
    })

if __name__ == "__main__":
    app.run(debug=True, port=5000)