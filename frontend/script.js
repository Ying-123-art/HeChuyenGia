const API_URL = "http://127.0.0.1:5000/api";
let busySlots = new Set();

function initBusyGrid() {
    const tbody = document.getElementById("busy-grid-body");
    tbody.innerHTML = "";
    for (let tiet = 1; tiet <= 10; tiet++) {
        const tr = document.createElement("tr");
        if (tiet === 6) tr.classList.add("session-divider");

        const tdLabel = document.createElement("td");
        tdLabel.textContent = `Tiết ${tiet}`;
        tr.appendChild(tdLabel);

        for (let thu = 2; thu <= 7; thu++) {
            const td = document.createElement("td");
            td.className = "slot-cell";
            const key = `${thu}-${tiet}`;
            td.dataset.key = key;
            td.onclick = () => toggleBusySlot(td, key);
            tr.appendChild(td);
        }
        tbody.appendChild(tr);
    }
}

function toggleBusySlot(cell, key) {
    if (busySlots.has(key)) {
        busySlots.delete(key);
        cell.classList.remove("busy");
        cell.textContent = "";
    } else {
        busySlots.add(key);
        cell.classList.add("busy");
        cell.textContent = "BẬN";
    }
}

function getBusySlotsArray() {
    return Array.from(busySlots).map(item => {
        const [thu, tiet] = item.split("-");
        return { thu: parseInt(thu), tiet: parseInt(tiet) };
    });
}

async function startSession() {
    busySlots.clear();
    initBusyGrid();
    document.getElementById("trace-list").innerHTML = "";
    document.getElementById("result-content").classList.add("hidden");
    document.getElementById("credit-badge").classList.add("hidden");
    document.getElementById("btn-print").classList.add("hidden");
    document.getElementById("result-placeholder").classList.remove("hidden");

    const qText = document.getElementById("question-text");
    qText.textContent = "Đang kết nối tới Prolog Server...";

    try {
        const res = await fetch(`${API_URL}/start`, { method: "POST" });
        if (!res.ok) throw new Error(`Lỗi Server (${res.status})`);
        const data = await res.json();
        renderStep(data);
    } catch (err) {
        qText.innerHTML = `<span style="color:#dc2626">Không kết nối được tới Backend (http://127.0.0.1:5000). Hãy kiểm tra lại terminal chạy <code>python backend/app.py</code>!</span>`;
        console.error(err);
    }
}

async function sendAnswer(key, value, label, questionText) {
    const li = document.createElement("li");
    li.innerHTML = `<strong>${questionText}</strong> &rarr; <span style="color:#16a34a">${label}</span>`;
    document.getElementById("trace-list").appendChild(li);

    const res = await fetch(`${API_URL}/answer`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
            key,
            value,
            busy_slots: getBusySlotsArray()
        })
    });
    const data = await res.json();
    renderStep(data);
}

function renderStep(data) {
    const qText = document.getElementById("question-text");
    const optContainer = document.getElementById("options-container");
    optContainer.innerHTML = "";

    if (data.status === "asking") {
        qText.textContent = data.question;

        if (data.multi) {
            // Giao diện chọn nhiều môn nợ bằng Checkbox + Nút Xác nhận + Nút Quay lại
            const listWrapper = document.createElement("div");
            listWrapper.className = "multi-list-scroll";

            const checkboxes = [];
            data.options.forEach(opt => {
                const labelEl = document.createElement("label");
                labelEl.className = "multi-item";

                const cb = document.createElement("input");
                cb.type = "checkbox";
                cb.value = opt.value;
                cb.dataset.label = opt.label;

                cb.onchange = () => {
                    if (opt.value === "khong_no" && cb.checked) {
                        checkboxes.forEach(other => { if (other !== cb) other.checked = false; });
                    } else if (opt.value !== "khong_no" && cb.checked) {
                        checkboxes.forEach(other => { if (other.value === "khong_no") other.checked = false; });
                    }
                };

                checkboxes.push(cb);
                labelEl.appendChild(cb);
                labelEl.appendChild(document.createTextNode(opt.label));
                listWrapper.appendChild(labelEl);
            });

            optContainer.appendChild(listWrapper);

            const confirmBtn = document.createElement("button");
            confirmBtn.className = "btn-confirm";
            confirmBtn.textContent = "Xác nhận danh sách môn nợ";
            confirmBtn.onclick = () => {
                const selected = checkboxes.filter(c => c.checked);
                if (selected.length === 0) {
                    alert("Vui lòng tick chọn ít nhất 1 môn nợ hoặc chọn 'Không nợ môn nào trong danh sách'!");
                    return;
                }
                const values = selected.map(c => c.value);
                const labels = selected.map(c => c.dataset.label).join(", ");
                sendAnswer(data.key, values, labels, data.question);
            };
            optContainer.appendChild(confirmBtn);

            // Nút quay lại chọn mục tiêu học tập khác nếu bấm nhầm
            const backBtn = document.createElement("button");
            backBtn.className = "btn-secondary";
            backBtn.style.width = "100%";
            backBtn.style.marginTop = "6px";
            backBtn.textContent = "⬅ Quay lại chọn mục tiêu học tập khác";
            backBtn.onclick = async () => {
                const traceList = document.getElementById("trace-list");
                if (traceList.lastElementChild) {
                    traceList.removeChild(traceList.lastElementChild);
                }
                const res = await fetch(`${API_URL}/answer`, {
                    method: "POST",
                    headers: { "Content-Type": "application/json" },
                    body: JSON.stringify({
                        key: "retract",
                        value: "quay_lai_muc_tieu",
                        busy_slots: getBusySlotsArray()
                    })
                });
                const nextData = await res.json();
                renderStep(nextData);
            };
            optContainer.appendChild(backBtn);
        } else {
            data.options.forEach(opt => {
                const btn = document.createElement("button");
                btn.className = "opt-btn";
                btn.textContent = opt.label;
                btn.onclick = () => sendAnswer(data.key, opt.value, opt.label, data.question);
                optContainer.appendChild(btn);
            });
        }
    } else {
        qText.textContent = "Đã hoàn tất quá trình suy diễn!";
        renderResults(data);
    }
}

function renderResults(data) {
    document.getElementById("result-placeholder").classList.add("hidden");
    document.getElementById("result-content").classList.remove("hidden");
    document.getElementById("btn-print").classList.remove("hidden");

    const badge = document.getElementById("credit-badge");
    badge.textContent = `Tổng tín chỉ: ${data.tong_tc} TC (Quy định: ${data.min_tc} - ${data.max_tc} TC)`;
    badge.style.background = data.tong_tc < data.min_tc ? "#fee2e2" : "#dbeafe";
    badge.style.color = data.tong_tc < data.min_tc ? "#b91c1c" : "#1e40af";
    badge.classList.remove("hidden");

    const warnBox = document.getElementById("warning-container");
    const warnList = document.getElementById("warning-list");
    warnList.innerHTML = "";
    if (data.warnings && data.warnings.length > 0) {
        warnBox.classList.remove("hidden");
        data.warnings.forEach(w => {
            const li = document.createElement("li");
            li.textContent = w;
            warnList.appendChild(li);
        });
    } else {
        warnBox.classList.add("hidden");
    }

    renderResultGrid(data.recommended);

    const recBody = document.getElementById("recommended-body");
    recBody.innerHTML = "";
    data.recommended.forEach(item => {
        const tr = document.createElement("tr");
        tr.innerHTML = `
            <td><strong>${item.ten_mon}</strong> (${item.ma_lop})</td>
            <td>${item.tin_chi} TC (${item.so_tiet} tiết)</td>
            <td>Thứ ${item.thu} (Tiết ${item.tiet_bd}-${item.tiet_kt})</td>
            <td style="color:#0369a1">${item.ly_do}</td>
        `;
        recBody.appendChild(tr);
    });

    const optBody = document.getElementById("optional-body");
    optBody.innerHTML = "";
    if (data.optional.length === 0) {
        optBody.innerHTML = `<tr><td colspan="3" style="color:#64748b;text-align:center;">Không có môn dự phòng thêm trong kỳ này.</td></tr>`;
    } else {
        data.optional.forEach(item => {
            const tr = document.createElement("tr");
            tr.innerHTML = `
                <td><strong>${item.ten_mon}</strong></td>
                <td>${item.tin_chi} TC (${item.so_tiet} tiết)</td>
                <td style="color:#075985">${item.ly_do}</td>
            `;
            optBody.appendChild(tr);
        });
    }

    const rejBody = document.getElementById("rejected-body");
    rejBody.innerHTML = "";
    data.rejected.forEach(item => {
        const tr = document.createElement("tr");
        tr.innerHTML = `
            <td><strong>${item.ten_mon}</strong></td>
            <td style="color:#b91c1c">${item.ly_do}</td>
        `;
        rejBody.appendChild(tr);
    });
}

function renderResultGrid(schedule) {
    const tbody = document.getElementById("result-grid-body");
    tbody.innerHTML = "";
    const skipCells = new Set();

    for (let tiet = 1; tiet <= 10; tiet++) {
        const tr = document.createElement("tr");
        if (tiet === 6) tr.classList.add("session-divider");

        const tdLabel = document.createElement("td");
        tdLabel.textContent = `Tiết ${tiet}`;
        tr.appendChild(tdLabel);

        for (let thu = 2; thu <= 7; thu++) {
            const cellKey = `${thu}-${tiet}`;
            if (skipCells.has(cellKey)) continue;

            const td = document.createElement("td");
            const course = schedule.find(c => c.thu === thu && c.tiet_bd === tiet);

            if (course) {
                const span = course.tiet_kt - course.tiet_bd + 1;
                td.rowSpan = span;
                td.className = "cell-course";
                td.innerHTML = `${course.ten_mon}<br><small>(${course.ma_lop} - ${span} tiết)</small>`;
                for (let t = tiet + 1; t <= course.tiet_kt; t++) {
                    skipCells.add(`${thu}-${t}`);
                }
            } else if (busySlots.has(cellKey)) {
                td.className = "cell-busy";
                td.textContent = "BẬN";
            }
            tr.appendChild(td);
        }
        tbody.appendChild(tr);
    }
}

document.getElementById("btn-reset").onclick = startSession;
startSession();