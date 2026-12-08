"""
Skinly - Visualisasi evaluasi model tanpa matplotlib.

Membaca artefak training (`training_summary_*.json`) lalu menghasilkan:
  - docs/visualisasi_model.html : dashboard interaktif (confusion matrix, metrik per kelas)
  - docs/visualisasi_model.md   : ringkasan Markdown + referensi gambar
  - docs/visualisasi_model.png  : confusion matrix heatmap (Pillow)

Pemakaian (dari folder backend):
    python ml_training/visualize_evaluation.py
    python ml_training/visualize_evaluation.py --summary app/ml/training_summary_20261116_074609.json
"""

from __future__ import annotations

import argparse
import html
import json
from datetime import datetime
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw, ImageFont

COLORS = {
    "combination": "#7C5CE7",
    "dry": "#F2994A",
    "normal": "#27AE60",
    "oily": "#EB5757",
}
PAGE_BG = "#F7FAFC"
CARD_BG = "#FFFFFF"
TEXT = "#1A202C"
MUTED = "#718096"


def load_summary(summary_path: Path) -> dict[str, Any]:
    if not summary_path.is_file():
        raise SystemExit(f"File summary tidak ditemukan: {summary_path}")
    data = json.loads(summary_path.read_text(encoding="utf-8"))
    if not isinstance(data, dict):
        raise SystemExit(f"Format summary tidak valid: {summary_path}")
    return data


def pick_summary(model_dir: Path) -> Path:
    candidates = sorted(model_dir.glob("training_summary_*.json"))
    if not candidates:
        raise SystemExit(f"Tidak ada training_summary_*.json di {model_dir}")
    return candidates[-1]


def fmt_pct(value: Any) -> str:
    if value is None:
        return "-"
    return f"{float(value) * 100:.1f}%"


def fmt(value: Any) -> str:
    if value is None:
        return "-"
    return f"{float(value):.4f}"


def heat_color(value: float, maximum: int) -> tuple[int, int, int]:
    ratio = value / max(maximum, 1)
    # Putih -> teal tua
    return (
        int(245 - ratio * 145),
        int(250 - ratio * 70),
        int(250 - ratio * 92),
    )


def load_font(size: int):
    candidates = [
        Path("C:/Windows/Fonts/segoeui.ttf"),
        Path("C:/Windows/Fonts/segoeuib.ttf"),
        Path("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"),
    ]
    for path in candidates:
        if path.is_file():
            return ImageFont.truetype(str(path), size=size)
    return ImageFont.load_default()


def draw_confusion_png(summary: dict[str, Any], out_path: Path) -> None:
    classes = summary.get("classes", [])
    matrix = summary.get("confusion_matrix", [])
    if not classes or not matrix:
        return

    cell = 92
    label_w = 130
    label_h = 84
    title_h = 70
    width = label_w + cell * len(classes) + 30
    height = title_h + label_h + cell * len(classes) + 30
    image = Image.new("RGB", (width, height), "#FFFFFF")
    draw = ImageDraw.Draw(image)
    font = load_font(17)
    font_bold = load_font(19)
    font_title = load_font(24)

    draw.text((24, 18), "Confusion Matrix - Model Aktif", fill=TEXT, font=font_title)
    created = summary.get("created_at", "-")
    draw.text((24, 48), f"Dibuat: {created}", fill=MUTED, font=font)

    max_value = max((int(v) for row in matrix for v in row), default=1)
    x0 = label_w
    y0 = title_h + label_h

    for col, name in enumerate(classes):
        x = x0 + col * cell + cell // 2
        draw.text((x, title_h + 35), name[:12], fill=TEXT, font=font_bold, anchor="mm")
    for row, name in enumerate(classes):
        y = y0 + row * cell + cell // 2
        draw.text((label_w - 14, y), name[:12], fill=TEXT, font=font_bold, anchor="rm")

    draw.text((x0 + cell * len(classes) // 2, title_h + 8), "Prediksi", fill=MUTED, font=font, anchor="mm")
    draw.text((18, y0 + cell * len(classes) // 2), "Aktual", fill=MUTED, font=font, anchor="mm")

    for row_index, row in enumerate(matrix):
        for col_index, value in enumerate(row):
            value = int(value)
            x = x0 + col_index * cell
            y = y0 + row_index * cell
            bg = heat_color(value, max_value)
            draw.rectangle([x, y, x + cell - 2, y + cell - 2], fill=bg, outline="#CBD5E0")
            text_color = "#FFFFFF" if value / max(max_value, 1) > 0.58 else TEXT
            draw.text(
                (x + cell / 2, y + cell / 2),
                str(value),
                fill=text_color,
                font=font_bold,
                anchor="mm",
            )

    out_path.parent.mkdir(parents=True, exist_ok=True)
    image.save(out_path)


def confusion_html(summary: dict[str, Any]) -> str:
    classes = summary.get("classes", [])
    matrix = summary.get("confusion_matrix", [])
    if not classes or not matrix:
        return "<p>Confusion matrix tidak tersedia.</p>"

    maximum = max((int(v) for row in matrix for v in row), default=1)
    head = "".join(f"<th>{html.escape(str(c))}</th>" for c in classes)
    rows = []
    for name, row in zip(classes, matrix):
        cells = []
        for value in row:
            value = int(value)
            alpha = 0.12 + 0.75 * value / max(maximum, 1)
            color = f"rgba(44, 126, 118, {alpha:.2f})"
            text_color = "#fff" if alpha > 0.55 else "#1A202C"
            cells.append(
                f'<td style="background:{color};color:{text_color}">{value}</td>'
            )
        rows.append(f"<tr><th>{html.escape(str(name))}</th>{''.join(cells)}</tr>")
    return (
        '<table class="matrix"><thead><tr><th>Aktual \\ Prediksi</th>'
        + head
        + "</tr></thead><tbody>"
        + "".join(rows)
        + "</tbody></table>"
    )


def per_class_html(summary: dict[str, Any]) -> str:
    per_class = summary.get("per_class", {})
    rows = []
    for name, metrics in per_class.items():
        color = COLORS.get(name, "#3182CE")
        precision = float(metrics.get("precision", 0))
        recall = float(metrics.get("recall", 0))
        f1 = float(metrics.get("f1", 0))
        rows.append(
            "<tr>"
            f'<td><span class="dot" style="background:{color}"></span>{html.escape(str(name))}</td>'
            f'<td>{precision:.3f}</td><td>{recall:.3f}</td><td>{f1:.3f}</td>'
            f'<td>{metrics.get("support", "-")}</td>'
            "</tr>"
        )
    return (
        "<table><thead><tr><th>Kelas</th><th>Precision</th><th>Recall</th>"
        "<th>F1</th><th>Support</th></tr></thead><tbody>"
        + "".join(rows)
        + "</tbody></table>"
    )


def metric_cards(summary: dict[str, Any]) -> str:
    metrics = [
        ("Accuracy", fmt_pct(summary.get("test_accuracy"))),
        ("Macro-F1", fmt(summary.get("test_macro_f1"))),
        ("Test Loss", fmt(summary.get("test_loss"))),
        ("ECE sesudah kalibrasi", fmt(summary.get("calibration", {}).get("ece_after"))),
    ]
    return "".join(
        f'<div class="metric-card"><div class="metric-label">{label}</div>'
        f'<div class="metric-value">{value}</div></div>'
        for label, value in metrics
    )


def render_html(summary: dict[str, Any], summary_path: Path, image_name: str) -> str:
    created = summary.get("created_at", "-")
    backbone = summary.get("backbone", "-")
    classes = ", ".join(summary.get("classes", []))
    rule = summary.get("rule_version", "-")
    return f"""<!DOCTYPE html>
<html lang="id">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Visualisasi Evaluasi Model Skinly</title>
<style>
  body {{ margin:0; font-family:Segoe UI, system-ui, sans-serif; background:{PAGE_BG}; color:{TEXT}; }}
  .container {{ max-width:1180px; margin:0 auto; padding:32px 20px 56px; }}
  h1 {{ margin:0 0 6px; font-size:30px; }}
  .subtitle {{ color:{MUTED}; margin-bottom:26px; }}
  .grid {{ display:grid; grid-template-columns:repeat(auto-fit,minmax(210px,1fr)); gap:16px; margin-bottom:22px; }}
  .metric-card, .card {{ background:{CARD_BG}; border-radius:14px; box-shadow:0 4px 18px rgba(26,32,44,.07); }}
  .metric-card {{ padding:20px; }}
  .metric-label {{ color:{MUTED}; font-size:13px; margin-bottom:8px; }}
  .metric-value {{ font-size:26px; font-weight:700; color:#2C7E76; }}
  .card {{ padding:22px; margin-bottom:22px; }}
  h2 {{ font-size:19px; margin:0 0 16px; }}
  table {{ border-collapse:collapse; width:100%; font-size:14px; }}
  th, td {{ padding:10px 12px; border:1px solid #E2E8F0; text-align:center; }}
  thead th {{ background:#EDF2F7; }}
  tbody th {{ background:#F7FAFC; text-align:left; }}
  .matrix th:first-child {{ min-width:130px; }}
  .dot {{ display:inline-block; width:9px; height:9px; border-radius:50%; margin-right:8px; }}
  img {{ max-width:100%; display:block; border:1px solid #E2E8F0; border-radius:10px; }}
  code {{ background:#EDF2F7; padding:2px 6px; border-radius:5px; }}
  .footer {{ color:{MUTED}; font-size:12px; margin-top:24px; }}
</style>
</head>
<body>
<div class="container">
  <h1>Visualisasi Evaluasi Model Skinly</h1>
  <div class="subtitle">
    Model <code>{html.escape(str(backbone))}</code> &middot; dibuat <code>{html.escape(str(created))}</code>
    &middot; kelas: {html.escape(str(classes))} &middot; aturan: {html.escape(str(rule))}
  </div>

  <div class="grid">{metric_cards(summary)}</div>

  <div class="card">
    <h2>Confusion Matrix</h2>
    {confusion_html(summary)}
  </div>

  <div class="card">
    <h2>Metrik per Kelas</h2>
    {per_class_html(summary)}
  </div>

  <div class="card">
    <h2>Gambar Confusion Matrix</h2>
    <img src="{html.escape(image_name)}" alt="Confusion matrix">
  </div>

  <div class="footer">Sumber: {html.escape(summary_path.as_posix())} &middot; Dibuat {datetime.now():%Y-%m-%d %H:%M}</div>
</div>
</body>
</html>
"""


def render_markdown(summary: dict[str, Any], summary_path: Path, image_name: str) -> str:
    classes = summary.get("classes", [])
    per_class = summary.get("per_class", {})
    lines = [
        "# Visualisasi Evaluasi Model Skinly",
        "",
        f"- Model: `{summary.get('backbone', '-')}`",
        f"- Dibuat: `{summary.get('created_at', '-')}`",
        f"- Kelas: {', '.join(classes)}",
        f"- Aturan: `{summary.get('rule_version', '-')}`",
        f"- Sumber: `{summary_path.as_posix()}`",
        "",
        "## Metrik Utama",
        "",
        "| Metrik | Nilai |",
        "| --- | --- |",
        f"| Accuracy | {fmt_pct(summary.get('test_accuracy'))} |",
        f"| Macro-F1 | {fmt(summary.get('test_macro_f1'))} |",
        f"| Test Loss | {fmt(summary.get('test_loss'))} |",
        f"| ECE setelah kalibrasi | {fmt(summary.get('calibration', {}).get('ece_after'))} |",
        "",
        "## Confusion Matrix",
        "",
        f"![Confusion matrix]({image_name})",
        "",
        "## Metrik per Kelas",
        "",
        "| Kelas | Precision | Recall | F1 | Support |",
        "| --- | --- | --- | --- | --- |",
    ]
    for name, metrics in per_class.items():
        lines.append(
            f"| {name} | {fmt(metrics.get('precision'))} | {fmt(metrics.get('recall'))} "
            f"| {fmt(metrics.get('f1'))} | {metrics.get('support', '-')} |"
        )
    lines += [
        "",
        "Dashboard interaktif: [visualisasi_model.html](visualisasi_model.html)",
        "",
    ]
    return "\n".join(lines)


def main() -> None:
    parser = argparse.ArgumentParser(description="Visualisasi evaluasi model Skinly")
    parser.add_argument("--summary", default=None, help="Path training_summary_*.json")
    parser.add_argument("--model-dir", default="app/ml", help="Folder model utama")
    parser.add_argument("--out-dir", default="../docs", help="Folder output visualisasi")
    args = parser.parse_args()

    summary_path = Path(args.summary).resolve() if args.summary else pick_summary(Path(args.model_dir))
    summary = load_summary(summary_path)
    out_dir = Path(args.out_dir).resolve()
    out_dir.mkdir(parents=True, exist_ok=True)

    image_path = out_dir / "visualisasi_model.png"
    html_path = out_dir / "visualisasi_model.html"
    md_path = out_dir / "visualisasi_model.md"

    draw_confusion_png(summary, image_path)
    html_path.write_text(render_html(summary, summary_path, image_path.name), encoding="utf-8")
    md_path.write_text(render_markdown(summary, summary_path, image_path.name), encoding="utf-8")

    print(f"Visualisasi HTML : {html_path.resolve()}")
    print(f"Visualisasi PNG  : {image_path.resolve()}")
    print(f"Ringkasan MD     : {md_path.resolve()}")


if __name__ == "__main__":
    main()
