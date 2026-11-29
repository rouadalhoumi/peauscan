"""Faux serveur PeauScan, pour tester l'app mobile sans la vraie API.

Lancement : python tools\fake_server\fake_server.py [mode]
Changer de mode sans redemarrer : GET /mode/<nom>
Modes : ok, overlay, uncertain, normal, no_face, too_large, error, slow
"""
import json
import struct
import sys
import time
import uuid
import zlib
from datetime import datetime, timezone
from email.parser import BytesParser
from email.policy import HTTP
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = 8000
MODES = ["ok", "overlay", "uncertain", "normal",
         "no_face", "too_large", "error", "slow"]
state = {"mode": "ok"}

DISCLAIMER = ("PeauScan n'est pas un dispositif médical. Les résultats ne "
              "remplacent pas l'avis d'un dermatologue.")


def level(score):
    if score < 34:
        return "low"
    return "moderate" if score < 67 else "high"


def jpeg_size(data):
    """Largeur et hauteur d'un JPEG, ou None."""
    i = 2
    while i + 9 < len(data):
        if data[i] != 0xFF:
            i += 1
            continue
        marker = data[i + 1]
        if marker == 0xFF:
            i += 1
            continue
        if marker in (0xC0, 0xC1, 0xC2, 0xC3, 0xC5, 0xC6, 0xC7,
                      0xC9, 0xCA, 0xCB, 0xCD, 0xCE, 0xCF):
            h = int.from_bytes(data[i + 5:i + 7], "big")
            w = int.from_bytes(data[i + 7:i + 9], "big")
            return w, h
        if marker in (0xD8, 0x01) or 0xD0 <= marker <= 0xD7:
            i += 2
            continue
        i += 2 + int.from_bytes(data[i + 2:i + 4], "big")
    return None


def make_overlay_png(size=64):
    """PNG semi-transparent : cadre rouge et croix (etire sur toute la photo)."""
    rows = []
    for y in range(size):
        row = bytearray([0])
        for x in range(size):
            border = x < 4 or y < 4 or x >= size - 4 or y >= size - 4
            diagonal = x == y or x + y == size - 1
            row += bytes((255, 0, 0, 160)) if (border or diagonal) \
                else bytes((0, 0, 0, 0))
        rows.append(bytes(row))

    def chunk(kind, data):
        body = kind + data
        return (struct.pack(">I", len(data)) + body
                + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF))

    return (b"\x89PNG\r\n\x1a\n"
            + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(b"".join(rows)))
            + chunk(b"IEND", b""))


def build_result(mode, host):
    base = {
        "scan_id": str(uuid.uuid4()),
        "created_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    }
    if mode in ("uncertain", "normal"):
        return {**base, "status": mode}  # cas le plus strict : rien d'autre

    with_overlay = mode == "overlay"
    boxes = [
        {"x": 0.41, "y": 0.33, "w": 0.06, "h": 0.06, "confidence": 0.86},
        {"x": 0.58, "y": 0.45, "w": 0.07, "h": 0.07, "confidence": 0.74},
    ] if with_overlay else []
    overlay = f"http://{host}/overlay.png" if with_overlay else None
    return {
        **base,
        "status": "ok",
        "overall": {
            "acne": {"level": level(48), "score": 48},
            "wrinkles": {"level": level(22), "score": 22, "area_pct": 3.4},
            "spots": {"level": level(71), "score": 71, "area_pct": 6.8},
        },
        "images": [
            {"angle": a, "overlay_url": overlay,
             "acne_boxes": boxes if a == "front" else []}
            for a in ("front", "left", "right")
        ],
        "recommendations": [
            {"problem": "acne", "level": level(48),
             "ingredients": ["acide salicylique", "niacinamide"],
             "routine": {"morning": ["Nettoyant doux", "Niacinamide", "SPF 50"],
                         "evening": ["Nettoyant doux", "Acide salicylique"]},
             "advice": ["Utilisez des produits non comédogènes"]},
            {"problem": "spots", "level": level(71),
             "ingredients": ["vitamine C", "acide azélaïque"],
             "routine": {"morning": ["Nettoyant doux", "Vitamine C", "SPF 50"],
                         "evening": ["Nettoyant doux", "Acide azélaïque"]},
             "advice": ["Protégez-vous du soleil tous les jours"]},
        ],
        "disclaimer": DISCLAIMER,
    }


def parse_scan(content_type, body):
    raw = (b"Content-Type: " + content_type.encode("latin-1")
           + b"\r\nMIME-Version: 1.0\r\n\r\n" + body)
    msg = BytesParser(policy=HTTP).parsebytes(raw)
    images, angles = [], []
    if not msg.is_multipart():
        return images, angles
    for part in msg.iter_parts():
        name = part.get_param("name", header="content-disposition")
        data = part.get_payload(decode=True) or b""
        if name == "images":
            images.append((part.get_filename(), part.get_content_type(), data))
        elif name == "angles":
            angles.append(data.decode("utf-8").strip())
    return images, angles


def check_upload(images, angles):
    """Affiche ce qui a ete recu et renvoie la liste des problemes."""
    problems = []
    print(f"   angles recus : {angles}")
    for i, (filename, ctype, data) in enumerate(images):
        angle = angles[i] if i < len(angles) else "?"
        is_jpeg = data[:3] == b"\xff\xd8\xff"
        size = jpeg_size(data) if is_jpeg else None
        print(f"   image {i + 1} : {filename} | {ctype} | {len(data) // 1024} Ko"
              f" | JPEG={'oui' if is_jpeg else 'NON'} | taille={size}"
              f" | angle={angle}")
        if not is_jpeg:
            problems.append(f"image {i + 1} n'est pas un JPEG")
        if size and min(size) < 720:
            print("   !! cote court < 720 px")
        if filename != f"{angle}.jpg":
            problems.append(f"nom de fichier inattendu : {filename} ({angle})")
    if len(images) != 3:
        problems.append(f"3 images attendues, {len(images)} recues")
    if sorted(angles) != ["front", "left", "right"]:
        problems.append(f"angles inattendus : {angles}")
    for p in problems:
        print(f"   !! {p}")
    return problems


class Handler(BaseHTTPRequestHandler):
    def _send(self, status, body, ctype="application/json; charset=utf-8"):
        if isinstance(body, (dict, list)):
            body = json.dumps(body, ensure_ascii=False).encode("utf-8")
        try:
            self.send_response(status)
            self.send_header("Content-Type", ctype)
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        except (BrokenPipeError, ConnectionResetError):
            print("   (le client a ferme la connexion avant la reponse)")

    def _read_body(self):
        length = int(self.headers.get("Content-Length") or 0)
        if length:
            return self.rfile.read(length)
        if "chunked" in (self.headers.get("Transfer-Encoding") or "").lower():
            data = b""
            while True:
                size = int(self.rfile.readline().split(b";")[0].strip() or b"0", 16)
                if size == 0:
                    self.rfile.readline()
                    break
                data += self.rfile.read(size)
                self.rfile.read(2)
            return data
        return b""

    def do_GET(self):
        path = self.path.split("?")[0]
        if path == "/health":
            self._send(200, {"status": "ok"})
        elif path == "/overlay.png":
            self._send(200, make_overlay_png(), "image/png")
        elif path.startswith("/mode/"):
            name = path[len("/mode/"):]
            if name in MODES:
                state["mode"] = name
                print(f"   >>> mode = {name}")
                self._send(200, {"mode": name})
            else:
                self._send(400, {"error": "unknown_mode", "modes": MODES})
        elif path == "/":
            self._send(200, {"mode": state["mode"], "modes": MODES})
        else:
            self._send(404, {"error": "not_found"})

    def do_POST(self):
        path = self.path.split("?")[0]
        body = self._read_body()  # toujours lire le corps avant de repondre
        if path != "/v1/scans":
            self._send(404, {"error": "not_found"})
            return

        mode = state["mode"]
        print(f"   mode = {mode} | corps recu : {len(body)} octets")
        images, angles = parse_scan(self.headers.get("Content-Type", ""), body)
        problems = check_upload(images, angles)
        if problems:
            self._send(400, {"error": "invalid_request", "details": problems})
            return

        if mode == "no_face":
            self._send(422, {"error": "no_face_detected"})
        elif mode == "too_large":
            self._send(413, {"error": "image_too_large"})
        elif mode == "error":
            self._send(500, {"error": "internal_error"})
        else:
            if mode == "slow":
                print("   attente de 70 s (le delai de l'app est de 60 s)...")
                time.sleep(70)
            self._send(200, build_result(mode, self.headers.get("Host", "")))


if __name__ == "__main__":
    if len(sys.argv) > 1:
        if sys.argv[1] not in MODES:
            sys.exit(f"Mode inconnu. Modes : {', '.join(MODES)}")
        state["mode"] = sys.argv[1]
    server = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    server.daemon_threads = True
    print(f"Faux serveur PeauScan : http://0.0.0.0:{PORT} (mode : {state['mode']})")
    print(f"Modes : {', '.join(MODES)}")
    print("Changer de mode : http://localhost:8000/mode/<nom>  |  Ctrl+C pour arreter")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nArret.")