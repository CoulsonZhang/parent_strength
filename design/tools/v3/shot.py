"""Render html pages to png in parallel. shot([(html_path, png_path, w, h, scale)])"""
import subprocess, tempfile, concurrent.futures as cf
from PIL import Image
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
def one(j):
    html, png, w, h, k = j
    with tempfile.TemporaryDirectory() as t:
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files", f"--user-data-dir={t}",
            f"--force-device-scale-factor={k}", f"--window-size={w},{h+160}", f"--screenshot={png}", "file://"+html],
            check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=50)
    im = Image.open(png).convert('RGB').crop((0, 0, round(w*k), round(h*k)))  # headless viewport is shorter than the window
    im.save(png); return png
def retry(j):
    try: return one(j)
    except subprocess.CalledProcessError: return one(j)  # headless Chrome occasionally aborts on start
def shot(jobs, n=2):
    with cf.ThreadPoolExecutor(n) as ex: return list(ex.map(retry, jobs))
