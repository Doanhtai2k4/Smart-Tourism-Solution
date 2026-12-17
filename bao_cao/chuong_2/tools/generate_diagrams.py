from __future__ import annotations

import html
import math
import textwrap
import xml.etree.ElementTree as ET
from dataclasses import dataclass, field
from pathlib import Path
from typing import Iterable

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[1]
DRAWIO_DIR = ROOT / "drawio"
SVG_DIR = ROOT / "exports" / "svg"
PNG_DIR = ROOT / "exports" / "png"

FONT_REGULAR = Path(r"C:\Windows\Fonts\arial.ttf")
FONT_BOLD = Path(r"C:\Windows\Fonts\arialbd.ttf")


@dataclass
class Shape:
    id: str
    kind: str
    x: int
    y: int
    w: int
    h: int
    label: str
    fill: str = "#FFFFFF"
    stroke: str = "#334155"
    font_color: str = "#0F172A"
    font_size: int = 26
    bold: bool = False
    dashed: bool = False

    @property
    def cx(self) -> float:
        return self.x + self.w / 2

    @property
    def cy(self) -> float:
        return self.y + self.h / 2


@dataclass
class Edge:
    id: str
    source: str
    target: str
    label: str = ""
    dashed: bool = False
    bidirectional: bool = False
    arrow: bool = True
    color: str = "#475569"


@dataclass
class Diagram:
    name: str
    title: str
    width: int
    height: int
    shapes: list[Shape] = field(default_factory=list)
    edges: list[Edge] = field(default_factory=list)

    def by_id(self, shape_id: str) -> Shape:
        return next(shape for shape in self.shapes if shape.id == shape_id)


def ensure_dirs() -> None:
    for directory in (DRAWIO_DIR, SVG_DIR, PNG_DIR):
        directory.mkdir(parents=True, exist_ok=True)


def drawio_style(shape: Shape) -> str:
    base = [
        "html=1",
        "whiteSpace=wrap",
        f"fillColor={shape.fill}",
        f"strokeColor={shape.stroke}",
        f"fontColor={shape.font_color}",
        f"fontSize={max(12, round(shape.font_size / 2))}",
        f"fontStyle={1 if shape.bold else 0}",
        "align=center",
        "verticalAlign=middle",
    ]
    if shape.kind == "ellipse":
        base.append("ellipse")
    elif shape.kind == "actor":
        base.extend(["shape=umlActor", "verticalLabelPosition=bottom", "verticalAlign=top"])
    elif shape.kind == "boundary":
        base.extend(["rounded=0", "fillColor=none", "strokeWidth=3", "verticalAlign=top", "align=left", "spacingTop=14", "spacingLeft=14"])
    elif shape.kind == "database":
        base.append("shape=cylinder3")
    else:
        base.extend(["rounded=1", "arcSize=14"])
    if shape.dashed:
        base.append("dashed=1")
    return ";".join(base) + ";"


def save_drawio(diagram: Diagram) -> Path:
    mxfile = ET.Element(
        "mxfile",
        {
            "host": "app.diagrams.net",
            "agent": "Codex chapter 2 generator",
            "version": "26.0.0",
        },
    )
    page = ET.SubElement(mxfile, "diagram", {"id": diagram.name, "name": "Trang-1"})
    graph = ET.SubElement(
        page,
        "mxGraphModel",
        {
            "dx": "1600",
            "dy": "900",
            "grid": "1",
            "gridSize": "10",
            "guides": "1",
            "tooltips": "1",
            "connect": "1",
            "arrows": "1",
            "fold": "1",
            "page": "1",
            "pageScale": "1",
            "pageWidth": str(diagram.width),
            "pageHeight": str(diagram.height),
            "math": "0",
            "shadow": "0",
        },
    )
    root = ET.SubElement(graph, "root")
    ET.SubElement(root, "mxCell", {"id": "0"})
    ET.SubElement(root, "mxCell", {"id": "1", "parent": "0"})

    for shape in diagram.shapes:
        value = shape.label.replace("\n", "<br>")
        cell = ET.SubElement(
            root,
            "mxCell",
            {
                "id": shape.id,
                "value": value,
                "style": drawio_style(shape),
                "vertex": "1",
                "parent": "1",
            },
        )
        ET.SubElement(
            cell,
            "mxGeometry",
            {
                "x": str(shape.x),
                "y": str(shape.y),
                "width": str(shape.w),
                "height": str(shape.h),
                "as": "geometry",
            },
        )

    for edge in diagram.edges:
        style = [
            "edgeStyle=orthogonalEdgeStyle",
            "rounded=1",
            "orthogonalLoop=1",
            "jettySize=auto",
            "html=1",
            f"strokeColor={edge.color}",
            "strokeWidth=2",
            f"endArrow={'block' if edge.arrow else 'none'}",
            f"endFill={1 if edge.arrow else 0}",
        ]
        if edge.bidirectional:
            style.extend(["startArrow=block", "startFill=1"])
        if edge.dashed:
            style.append("dashed=1")
        cell = ET.SubElement(
            root,
            "mxCell",
            {
                "id": edge.id,
                "value": edge.label,
                "style": ";".join(style) + ";",
                "edge": "1",
                "parent": "1",
                "source": edge.source,
                "target": edge.target,
            },
        )
        ET.SubElement(cell, "mxGeometry", {"relative": "1", "as": "geometry"})

    path = DRAWIO_DIR / f"{diagram.name}.drawio"
    ET.indent(mxfile, space="  ")
    ET.ElementTree(mxfile).write(path, encoding="utf-8", xml_declaration=True)
    return path


def svg_text_lines(label: str, max_chars: int = 34) -> list[str]:
    lines: list[str] = []
    for paragraph in label.split("\n"):
        wrapped = textwrap.wrap(paragraph, width=max_chars, break_long_words=False)
        lines.extend(wrapped or [""])
    return lines


def shape_boundary_point(source: Shape, target: Shape) -> tuple[float, float]:
    dx = target.cx - source.cx
    dy = target.cy - source.cy
    if dx == 0 and dy == 0:
        return source.cx, source.cy
    if source.kind == "ellipse":
        rx, ry = source.w / 2, source.h / 2
        scale = 1 / math.sqrt((dx * dx) / (rx * rx) + (dy * dy) / (ry * ry))
        return source.cx + dx * scale, source.cy + dy * scale
    scale = min(
        (source.w / 2) / abs(dx) if dx else float("inf"),
        (source.h / 2) / abs(dy) if dy else float("inf"),
    )
    return source.cx + dx * scale, source.cy + dy * scale


def arrow_points(start: tuple[float, float], end: tuple[float, float], size: int = 18) -> list[tuple[float, float]]:
    angle = math.atan2(end[1] - start[1], end[0] - start[0])
    return [
        end,
        (
            end[0] - size * math.cos(angle - math.pi / 6),
            end[1] - size * math.sin(angle - math.pi / 6),
        ),
        (
            end[0] - size * math.cos(angle + math.pi / 6),
            end[1] - size * math.sin(angle + math.pi / 6),
        ),
    ]


def save_svg(diagram: Diagram) -> Path:
    svg: list[str] = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{diagram.width}" height="{diagram.height}" viewBox="0 0 {diagram.width} {diagram.height}">',
        '<defs><filter id="shadow" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="5" stdDeviation="6" flood-opacity="0.14"/></filter></defs>',
        '<rect width="100%" height="100%" fill="#F8FAFC"/>',
        f'<text x="{diagram.width / 2}" y="60" text-anchor="middle" font-family="Arial" font-size="38" font-weight="700" fill="#0F172A">{html.escape(diagram.title)}</text>',
    ]

    for edge in diagram.edges:
        source = diagram.by_id(edge.source)
        target = diagram.by_id(edge.target)
        start = shape_boundary_point(source, target)
        end = shape_boundary_point(target, source)
        dash = ' stroke-dasharray="12 10"' if edge.dashed else ""
        svg.append(
            f'<line x1="{start[0]:.1f}" y1="{start[1]:.1f}" x2="{end[0]:.1f}" y2="{end[1]:.1f}" stroke="{edge.color}" stroke-width="4"{dash}/>'
        )
        if edge.arrow:
            head = arrow_points(start, end)
            svg.append(
                '<polygon points="{}" fill="{}"/>'.format(
                    " ".join(f"{x:.1f},{y:.1f}" for x, y in head), edge.color
                )
            )
        if edge.bidirectional:
            tail = arrow_points(end, start)
            svg.append(
                '<polygon points="{}" fill="{}"/>'.format(
                    " ".join(f"{x:.1f},{y:.1f}" for x, y in tail), edge.color
                )
            )
        if edge.label:
            mx, my = (start[0] + end[0]) / 2, (start[1] + end[1]) / 2 - 10
            label = html.escape(edge.label)
            svg.append(f'<rect x="{mx - 90:.1f}" y="{my - 25:.1f}" width="180" height="34" rx="8" fill="#F8FAFC"/>')
            svg.append(f'<text x="{mx:.1f}" y="{my:.1f}" text-anchor="middle" font-family="Arial" font-size="18" fill="#334155">{label}</text>')

    for shape in diagram.shapes:
        dash = ' stroke-dasharray="12 10"' if shape.dashed else ""
        shadow = ' filter="url(#shadow)"' if shape.kind not in {"actor", "boundary"} else ""
        if shape.kind == "ellipse":
            svg.append(
                f'<ellipse cx="{shape.cx}" cy="{shape.cy}" rx="{shape.w / 2}" ry="{shape.h / 2}" fill="{shape.fill}" stroke="{shape.stroke}" stroke-width="3"{dash}{shadow}/>'
            )
        elif shape.kind == "actor":
            head_y = shape.y + 35
            svg.extend(
                [
                    f'<circle cx="{shape.cx}" cy="{head_y}" r="24" fill="#FFFFFF" stroke="{shape.stroke}" stroke-width="4"/>',
                    f'<line x1="{shape.cx}" y1="{head_y + 24}" x2="{shape.cx}" y2="{shape.y + 105}" stroke="{shape.stroke}" stroke-width="4"/>',
                    f'<line x1="{shape.cx - 42}" y1="{shape.y + 72}" x2="{shape.cx + 42}" y2="{shape.y + 72}" stroke="{shape.stroke}" stroke-width="4"/>',
                    f'<line x1="{shape.cx}" y1="{shape.y + 105}" x2="{shape.cx - 38}" y2="{shape.y + 145}" stroke="{shape.stroke}" stroke-width="4"/>',
                    f'<line x1="{shape.cx}" y1="{shape.y + 105}" x2="{shape.cx + 38}" y2="{shape.y + 145}" stroke="{shape.stroke}" stroke-width="4"/>',
                ]
            )
        else:
            rx = 20 if shape.kind != "boundary" else 0
            fill = shape.fill if shape.kind != "boundary" else "none"
            stroke_width = 4 if shape.kind == "boundary" else 3
            svg.append(
                f'<rect x="{shape.x}" y="{shape.y}" width="{shape.w}" height="{shape.h}" rx="{rx}" fill="{fill}" stroke="{shape.stroke}" stroke-width="{stroke_width}"{dash}{shadow}/>'
            )

        if shape.kind == "boundary":
            svg.append(
                f'<text x="{shape.x + 24}" y="{shape.y + 42}" font-family="Arial" font-size="28" font-weight="700" fill="{shape.font_color}">{html.escape(shape.label)}</text>'
            )
            continue

        lines = svg_text_lines(shape.label, max(12, int(shape.w / (shape.font_size * 0.58))))
        line_height = shape.font_size * 1.25
        if shape.kind == "actor":
            start_y = shape.y + shape.h - 10
        else:
            start_y = shape.cy - ((len(lines) - 1) * line_height) / 2 + shape.font_size * 0.35
        weight = "700" if shape.bold else "400"
        for index, line in enumerate(lines):
            svg.append(
                f'<text x="{shape.cx}" y="{start_y + index * line_height:.1f}" text-anchor="middle" font-family="Arial" font-size="{shape.font_size}" font-weight="{weight}" fill="{shape.font_color}">{html.escape(line)}</text>'
            )

    svg.append("</svg>")
    path = SVG_DIR / f"{diagram.name}.svg"
    path.write_text("\n".join(svg), encoding="utf-8")
    return path


def load_font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    path = FONT_BOLD if bold else FONT_REGULAR
    return ImageFont.truetype(str(path), size=size)


def fit_lines(draw: ImageDraw.ImageDraw, text: str, font: ImageFont.FreeTypeFont, max_width: int) -> list[str]:
    lines: list[str] = []
    for paragraph in text.split("\n"):
        words = paragraph.split()
        if not words:
            lines.append("")
            continue
        line = words[0]
        for word in words[1:]:
            candidate = f"{line} {word}"
            if draw.textbbox((0, 0), candidate, font=font)[2] <= max_width:
                line = candidate
            else:
                lines.append(line)
                line = word
        lines.append(line)
    return lines


def save_png(diagram: Diagram) -> Path:
    image = Image.new("RGB", (diagram.width, diagram.height), "#F8FAFC")
    draw = ImageDraw.Draw(image)
    title_font = load_font(38, True)
    draw.text((diagram.width / 2, 55), diagram.title, font=title_font, fill="#0F172A", anchor="mm")

    for edge in diagram.edges:
        source = diagram.by_id(edge.source)
        target = diagram.by_id(edge.target)
        start = shape_boundary_point(source, target)
        end = shape_boundary_point(target, source)
        if edge.dashed:
            total = math.dist(start, end)
            if total > 0:
                dx = (end[0] - start[0]) / total
                dy = (end[1] - start[1]) / total
                offset = 0.0
                while offset < total:
                    segment_end = min(offset + 16, total)
                    draw.line(
                        (
                            start[0] + dx * offset,
                            start[1] + dy * offset,
                            start[0] + dx * segment_end,
                            start[1] + dy * segment_end,
                        ),
                        fill=edge.color,
                        width=4,
                    )
                    offset += 28
        else:
            draw.line((*start, *end), fill=edge.color, width=4)
        if edge.arrow:
            draw.polygon(arrow_points(start, end), fill=edge.color)
        if edge.bidirectional:
            draw.polygon(arrow_points(end, start), fill=edge.color)
        if edge.label:
            label_font = load_font(18)
            mx, my = (start[0] + end[0]) / 2, (start[1] + end[1]) / 2 - 18
            bbox = draw.textbbox((mx, my), edge.label, font=label_font, anchor="mm")
            draw.rounded_rectangle((bbox[0] - 10, bbox[1] - 6, bbox[2] + 10, bbox[3] + 6), radius=6, fill="#F8FAFC")
            draw.text((mx, my), edge.label, font=label_font, fill="#334155", anchor="mm")

    for shape in diagram.shapes:
        outline = shape.stroke
        if shape.kind == "ellipse":
            draw.ellipse((shape.x, shape.y, shape.x + shape.w, shape.y + shape.h), fill=shape.fill, outline=outline, width=3)
        elif shape.kind == "actor":
            head_y = shape.y + 35
            draw.ellipse((shape.cx - 24, head_y - 24, shape.cx + 24, head_y + 24), fill="#FFFFFF", outline=outline, width=4)
            draw.line((shape.cx, head_y + 24, shape.cx, shape.y + 105), fill=outline, width=4)
            draw.line((shape.cx - 42, shape.y + 72, shape.cx + 42, shape.y + 72), fill=outline, width=4)
            draw.line((shape.cx, shape.y + 105, shape.cx - 38, shape.y + 145), fill=outline, width=4)
            draw.line((shape.cx, shape.y + 105, shape.cx + 38, shape.y + 145), fill=outline, width=4)
        elif shape.kind == "boundary":
            draw.rectangle((shape.x, shape.y, shape.x + shape.w, shape.y + shape.h), outline=outline, width=4)
            draw.text((shape.x + 24, shape.y + 24), shape.label, font=load_font(28, True), fill=shape.font_color)
            continue
        else:
            draw.rounded_rectangle((shape.x, shape.y, shape.x + shape.w, shape.y + shape.h), radius=22, fill=shape.fill, outline=outline, width=3)

        font = load_font(shape.font_size, shape.bold)
        lines = fit_lines(draw, shape.label, font, max(80, shape.w - 36))
        line_height = shape.font_size * 1.28
        if shape.kind == "actor":
            start_y = shape.y + shape.h - 8
        else:
            start_y = shape.cy - ((len(lines) - 1) * line_height) / 2
        for idx, line in enumerate(lines):
            draw.text((shape.cx, start_y + idx * line_height), line, font=font, fill=shape.font_color, anchor="mm")

    path = PNG_DIR / f"{diagram.name}.png"
    image.save(path, format="PNG", optimize=True)
    return path


def architecture_diagram() -> Diagram:
    shapes = [
        Shape("user", "actor", 55, 280, 150, 210, "Người dùng", font_size=25, bold=True),
        Shape("admin", "actor", 55, 880, 150, 210, "Quản trị viên", font_size=25, bold=True),
        Shape("mobile", "rect", 300, 180, 400, 440, "ỨNG DỤNG FLUTTER\nAndroid và iOS\n\nGiao diện người dùng\nRiverpod\nGoRouter\nRepositories và Dio", fill="#DBEAFE", stroke="#2563EB", bold=True),
        Shape("admin_ui", "rect", 300, 780, 400, 330, "GIAO DIỆN QUẢN TRỊ WEB\nFlutter Web\n\nDashboard\nNgười dùng và chuyến đi\nĐiểm đến\nKiểm duyệt đánh giá, báo cáo", fill="#E0E7FF", stroke="#4F46E5", bold=True),
        Shape("api", "rect", 850, 360, 430, 520, "FASTAPI BACKEND\nREST API và Pydantic\n\nAI Trip Planner\nĐiều chỉnh lịch trình\nChatbot theo ngữ cảnh\nTham gia chuyến đi\nPacking list\nAnalytics API", fill="#F3E8FF", stroke="#7C3AED", bold=True),
        Shape("firebase", "rect", 1450, 160, 470, 330, "FIREBASE CLOUD\n\nAuthentication\nCloud Firestore\nFirebase Storage\nSecurity Rules\nThông báo theo người dùng", fill="#FEF3C7", stroke="#D97706", bold=True),
        Shape("ai_ml", "rect", 1450, 565, 470, 410, "KHỐI AI VÀ HỌC MÁY\n\nGroq Llama 3.3\nRAG và Prompt Engineering\nTwo-Tower Recommender\nCold Start và Trending\nK-Means, PCA\nRetrain Pipeline", fill="#DCFCE7", stroke="#16A34A", bold=True),
        Shape("external", "rect", 1450, 1050, 470, 250, "DỊCH VỤ BÊN THỨ BA\nOpenStreetMap\nOpen-Meteo\nUnsplash\nGoogle Places và liên kết đặt chỗ", fill="#FCE7F3", stroke="#DB2777", bold=True),
    ]
    edges = [
        Edge("e1", "user", "mobile", "Tương tác"),
        Edge("e2", "admin", "admin_ui", "Quản trị"),
        Edge("e3", "mobile", "api", "HTTPS và JSON", bidirectional=True),
        Edge("e4", "admin_ui", "api", "API quản trị", bidirectional=True),
        Edge("e5", "mobile", "firebase", "Auth và dữ liệu", bidirectional=True),
        Edge("e6", "admin_ui", "firebase", "Dữ liệu quản trị", bidirectional=True),
        Edge("e7", "api", "firebase", "Admin SDK", bidirectional=True),
        Edge("e8", "api", "ai_ml", "Suy luận", bidirectional=True),
        Edge("e9", "api", "external", "Tra cứu", bidirectional=True),
        Edge("e10", "mobile", "external", "Bản đồ và liên kết", bidirectional=True),
        Edge("e11", "ai_ml", "firebase", "Dữ liệu huấn luyện", bidirectional=True),
    ]
    return Diagram(
        "2.2.1_kien_truc_tong_the",
        "Hình 2.1. Kiến trúc tổng thể hệ thống Trekko",
        2050,
        1380,
        shapes,
        edges,
    )


def general_use_case_diagram() -> Diagram:
    shapes = [
        Shape("boundary", "boundary", 280, 105, 1780, 1370, "HỆ THỐNG TREKKO", fill="#FFFFFF", stroke="#334155", bold=True),
        Shape("guest", "actor", 40, 230, 160, 210, "Khách", font_size=25, bold=True),
        Shape("user", "actor", 40, 720, 160, 210, "Người dùng", font_size=25, bold=True),
        Shape("admin", "actor", 2140, 990, 160, 210, "Quản trị viên", font_size=25, bold=True),
        Shape("external", "actor", 2140, 350, 170, 220, "Dịch vụ AI và\nbên thứ ba", font_size=23, bold=True),
        Shape("uc_account", "ellipse", 410, 205, 400, 140, "Xác thực, hồ sơ và\nthiết lập sở thích", fill="#DBEAFE", stroke="#2563EB", bold=True),
        Shape("uc_explore", "ellipse", 950, 205, 400, 140, "Khám phá, tìm kiếm\nvà tương tác điểm đến", fill="#DCFCE7", stroke="#16A34A", bold=True),
        Shape("uc_recommend", "ellipse", 1490, 205, 400, 140, "Nhận gợi ý\ncá nhân hóa", fill="#DCFCE7", stroke="#16A34A", bold=True),
        Shape("uc_create", "ellipse", 410, 600, 400, 140, "Tạo lịch trình\nbằng AI", fill="#F3E8FF", stroke="#7C3AED", bold=True),
        Shape("uc_manage", "ellipse", 950, 600, 400, 140, "Quản lý chuyến đi\nvà các tiện ích", fill="#F3E8FF", stroke="#7C3AED", bold=True),
        Shape("uc_collab", "ellipse", 1490, 600, 400, 140, "Chia sẻ, tham gia\nvà trò chuyện nhóm", fill="#F3E8FF", stroke="#7C3AED", bold=True),
        Shape("uc_followup", "ellipse", 410, 995, 400, 140, "Đánh giá, báo cáo,\nlịch sử và thông báo", fill="#FEF3C7", stroke="#D97706", bold=True),
        Shape("uc_admin_user", "ellipse", 950, 995, 400, 140, "Quản lý người dùng\nvà thống kê", fill="#FCE7F3", stroke="#DB2777", bold=True),
        Shape("uc_admin_content", "ellipse", 1490, 995, 400, 140, "Quản lý điểm đến,\nchuyến đi và kiểm duyệt", fill="#FCE7F3", stroke="#DB2777", bold=True),
    ]
    edges = [
        Edge("u1", "guest", "uc_account", arrow=False),
        Edge("u2", "user", "uc_account", arrow=False),
        Edge("u3", "user", "uc_explore", arrow=False),
        Edge("u4", "user", "uc_recommend", arrow=False),
        Edge("u5", "user", "uc_create", arrow=False),
        Edge("u6", "user", "uc_manage", arrow=False),
        Edge("u7", "user", "uc_collab", arrow=False),
        Edge("u8", "user", "uc_followup", arrow=False),
        Edge("u9", "admin", "uc_admin_user", arrow=False),
        Edge("u10", "admin", "uc_admin_content", arrow=False),
        Edge("u11", "external", "uc_explore", dashed=True, arrow=False),
        Edge("u12", "external", "uc_recommend", dashed=True, arrow=False),
        Edge("u13", "external", "uc_create", dashed=True, arrow=False),
        Edge("u14", "external", "uc_manage", dashed=True, arrow=False),
        Edge("u15", "uc_create", "uc_recommend", "«include»", dashed=True),
    ]
    return Diagram(
        "2.4.1_use_case_tong_quat",
        "Hình 2.2. Biểu đồ Use Case tổng quát",
        2350,
        1560,
        shapes,
        edges,
    )


def generate(diagrams: Iterable[Diagram]) -> None:
    ensure_dirs()
    for diagram in diagrams:
        drawio = save_drawio(diagram)
        svg = save_svg(diagram)
        png = save_png(diagram)
        print(f"Generated: {drawio.relative_to(ROOT)}")
        print(f"Generated: {svg.relative_to(ROOT)}")
        print(f"Generated: {png.relative_to(ROOT)}")


if __name__ == "__main__":
    generate([architecture_diagram(), general_use_case_diagram()])
