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
    "duoi_2": "Dưới 2.0 (Học lực Yếu / Cảnh báo)",
    "tu_2_den_2_5": "Từ 2.0 đến 2.5 (Trung bình)",
    "tren_2_5": "Trên 2.5 (Khá / Giỏi)",
    "dung_tien_do": "Học đúng tiến độ tốt nghiệp",
    "hoc_vuot": "Học vượt tín chỉ (Đăng ký thêm môn kỳ kế tiếp)",
    "cai_thien_gpa": "Học cải thiện GPA",
    "hoc_lai_no": "Ưu tiên học lại môn nợ",
    "khong_no": "Không nợ môn nào trong danh sách",
    "khong_ct": "Không chọn môn cải thiện"
}

mon_info_map = {}
for m in prolog.query("mon_hoc(Ma, Ten, _, _, KyDX, _)"):
    mon_info_map[str(m["Ma"])] = f"{m['Ten']} (Kỳ {m['KyDX']})"

def format_option_label(opt_str):
    if opt_str in LABELS:
        return LABELS[opt_str]
    if opt_str.startswith("no_"):
        ma = opt_str[3:]
        return f"Nợ môn {mon_info_map.get(ma, ma)}"
    if opt_str.startswith("ct_"):
        ma = opt_str[3:]
        return f"Cải thiện môn {mon_info_map.get(ma, ma)}"
    return opt_str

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

    if value == "quay_lai_muc_tieu":
        list(prolog.query("retract_muc_tieu"))
    elif key == "mon_no":
        if not isinstance(value, list) or not value:
            return jsonify({"error": "Danh sách môn nợ không hợp lệ."}), 400

        valid_options = {f"no_{ma}" for ma in mon_info_map} | {"khong_no"}
        if any(not isinstance(option, str) or option not in valid_options for option in value):
            return jsonify({"error": "Danh sách môn nợ chứa lựa chọn không hợp lệ."}), 400
        if "khong_no" in value and len(value) > 1:
            return jsonify({"error": "Không thể chọn 'không nợ môn' cùng các môn nợ."}), 400

        val_list = value
        prolog_list = "[" + ", ".join(val_list) + "]"
        list(prolog.query(f"assert_mon_no_list({prolog_list})"))
    elif key and value:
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
    options = [{"value": str(opt), "label": format_option_label(str(opt))} for opt in q_res["Options"]]

    if key != "done":
        return jsonify({
            "status": "asking",
            "key": key,
            "multi": (key == "mon_no"),
            "question": text,
            "options": options
        })

    res = list(prolog.query("phan_loai_ket_qua(NhomNenDK, NhomCoTheDK, MinTC, MaxTC, TongTC)"))[0]
    min_tc = int(res["MinTC"])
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

    warn_res = list(prolog.query(f"sinh_canh_bao({tong_tc}, DanhSachCanhBao)"))[0]
    warnings = [str(w) for w in warn_res["DanhSachCanhBao"]]

    return jsonify({
        "status": "completed",
        "min_tc": min_tc,
        "max_tc": max_tc,
        "tong_tc": tong_tc,
        "warnings": warnings,
        "recommended": recommended,
        "optional": optional,
        "rejected": rejected
    })

if __name__ == "__main__":
    app.run(debug=True, port=5000)