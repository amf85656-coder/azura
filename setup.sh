#!/data/data/com.termux/files/usr/bin/bash
# setup.sh - Persiapan tools dan server Azura di Termux native.
# Jalankan hanya di Termux native: bash ~/azura/setup.sh
# Script ini tidak menimpa ~/azura.py atau file konfigurasi yang sudah ada.

set -u

if [ -z "${PREFIX:-}" ] || [ ! -d "$PREFIX" ]; then
    echo "[!] Harus dijalankan di Termux native (variabel PREFIX tidak ditemukan)."
    exit 1
fi

HOME="${HOME:-/data/data/com.termux/files/home}"
AZURA_PY="$HOME/azura.py"
AZURA_WL="$HOME/.azura_wl.txt"
GO_BIN="$HOME/go/bin"
AZURA_PY_URL="https://raw.githubusercontent.com/GITHUB_amf85656-coder/azura/main/azura.py"

export PATH="$PATH:$GO_BIN"

echo "[*] Menyiapkan akses storage..."
termux-setup-storage 2>/dev/null || true

echo "[*] Update paket Termux..."
pkg update -y || echo "[!] pkg update gagal, lanjut..."

echo "[*] Install paket dasar..."
pkg install -y python python-pip git golang nmap openssl libpcap curl wget jq unzip ttyd openssh tcpdump apktool nodejs-lts || echo "[!] Sebagian paket gagal dipasang, lanjut..."

echo "[*] Upgrade pip..."
pip install --upgrade pip 2>/dev/null || echo "[!] Upgrade pip tidak didukung/dilewati, lanjut..."

echo "[*] Install library Python..."
pip install flask requests colorama sqlalchemy aiodns tomli langdetect requests-futures PySocks stem dnspython aiohttp beautifulsoup4 netaddr pyyaml || echo "[!] Sebagian library Python gagal dipasang, lanjut..."

echo "[*] Install tool OSINT Python (tanpa dependensi)..."
for pkg in sherlock-project maigret holehe sqlmap; do
    if pip install --no-deps "$pkg"; then
        echo "[OK] $pkg"
    else
        echo "[!] Gagal install $pkg, lanjut..."
    fi
done

clone_if_missing() {
    local url="$1"
    local dest="$2"
    if [ -e "$dest" ]; then
        echo "[=] Sudah ada, dipreserve: $dest"
        return 0
    fi
    echo "[*] Clone $url -> $dest"
    if git clone --depth 1 "$url" "$dest"; then
        echo "[OK] Clone $dest"
    else
        echo "[!] Gagal clone $dest, lanjut..."
    fi
}

echo "[*] Clone repo pendukung (hanya jika belum ada)..."
clone_if_missing "https://github.com/htr-tech/zphisher.git" "$HOME/zphisher"
clone_if_missing "https://github.com/thewhiteh4t/seeker.git" "$HOME/seeker"
clone_if_missing "https://github.com/commixproject/commix.git" "$HOME/commix"
clone_if_missing "https://github.com/smicallef/spiderfoot.git" "$HOME/spiderfoot"
clone_if_missing "https://github.com/laramies/theHarvester.git" "$HOME/theHarvester"
clone_if_missing "https://github.com/sullo/nikto.git" "$HOME/nikto"

echo "[*] Menyiapkan symlink nikto..."
NIKTO_PL=""
if [ -f "$HOME/nikto/program/nikto.pl" ]; then
    NIKTO_PL="$HOME/nikto/program/nikto.pl"
elif [ -f "$HOME/nikto/nikto.pl" ]; then
    NIKTO_PL="$HOME/nikto/nikto.pl"
fi

if [ -n "$NIKTO_PL" ]; then
    chmod +x "$NIKTO_PL" 2>/dev/null || true
    if [ -e "$PREFIX/bin/nikto" ]; then
        echo "[=] $PREFIX/bin/nikto sudah ada, dipreserve"
    else
        if ln -s "$NIKTO_PL" "$PREFIX/bin/nikto"; then
            echo "[OK] Symlink nikto -> $NIKTO_PL"
        else
            echo "[!] Gagal membuat symlink nikto"
        fi
    fi
else
    echo "[!] nikto.pl tidak ditemukan, symlink nikto dilewati"
fi

echo "[*] Menyiapkan launcher commix (jika belum ada)..."
if [ -f "$HOME/commix/commix.py" ]; then
    chmod +x "$HOME/commix/commix.py" 2>/dev/null || true
    if [ -e "$PREFIX/bin/commix" ]; then
        echo "[=] $PREFIX/bin/commix sudah ada, dipreserve"
    else
        ln -s "$HOME/commix/commix.py" "$PREFIX/bin/commix" 2>/dev/null || true
    fi
fi

echo "[*] Menambahkan ~/go/bin ke PATH di ~/.bashrc..."
if grep -qxF 'export PATH=$PATH:$HOME/go/bin' "$HOME/.bashrc" 2>/dev/null; then
    echo "[=] PATH sudah ada di ~/.bashrc"
else
    echo 'export PATH=$PATH:$HOME/go/bin' >> "$HOME/.bashrc"
    echo "[OK] PATH ditambahkan ke ~/.bashrc"
fi

echo "[*] Install Go tools..."
for mod in \
    github.com/ffuf/ffuf/v2@latest \
    github.com/OJ/gobuster/v3@latest \
    github.com/projectdiscovery/nuclei/v3/cmd/nuclei@latest \
    github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest \
    github.com/projectdiscovery/httpx/cmd/httpx@latest \
    github.com/hahwul/dalfox/v2@latest; do
    if go install "$mod"; then
        echo "[OK] go install $mod"
    else
        echo "[!] Gagal go install $mod, lanjut..."
    fi
done

echo "[*] Menyalin binary Go ke $PREFIX/bin..."
if [ -d "$GO_BIN" ]; then
    cp -f "$GO_BIN"/* "$PREFIX/bin/" 2>/dev/null || echo "[!] Tidak ada binary Go untuk disalin"
else
    echo "[!] Folder $GO_BIN belum ada"
fi

echo "[*] Memeriksa ~/azura.py..."
if [ -f "$AZURA_PY" ]; then
    echo "[=] $AZURA_PY sudah ada, dipreserve (tidak ditimpa)"
else
    echo "[*] $AZURA_PY belum ada, mengunduh..."
    TMP_AZURA="$HOME/.azura.py.download.$$"
    if curl -L --fail -o "$TMP_AZURA" "$AZURA_PY_URL"; then
        mv "$TMP_AZURA" "$AZURA_PY"
        echo "[OK] $AZURA_PY berhasil diunduh"
    else
        echo "[!] Gagal mengunduh $AZURA_PY (pastikan URL/GITHUB_amf85656-coder sudah benar)"
    fi
fi

echo "[*] Menyiapkan wordlist umum..."
if [ -f "$AZURA_WL" ]; then
    echo "[=] $AZURA_WL sudah ada, dipreserve"
else
    cat > "$AZURA_WL" <<'WORDLIST'
admin
administrator
root
user
guest
test
demo
azura
server
webmaster
admin123
password
password123
passw0rd
123456
12345678
123456789
1234567890
qwerty
letmein
welcome
login
secret
backup
index
home
dashboard
panel
cpanel
controlpanel
login.php
admin.php
index.php
config.php
setup
install
uploads
upload
images
img
css
js
assets
static
api
v1
v2
db
database
sql
phpmyadmin
pma
wp-admin
wp-login.php
wordpress
robots.txt
sitemap.xml
.git
.env
server-status
actuator
health
status
debug
console
terminal
shell
cmd
exec
WORDLIST
    echo "[OK] Wordlist dibuat: $AZURA_WL"
fi

echo "[*] Verifikasi tools..."
for cmd in nmap nikto sqlmap nuclei subfinder httpx ffuf gobuster dalfox commix ttyd; do
    if command -v "$cmd" >/dev/null 2>&1; then
        echo "[OK] $cmd -> $(command -v "$cmd")"
    else
        echo "[SKIP] $cmd tidak ditemukan di PATH"
    fi
done

echo ""
echo "=============================================="
echo "[*] Setup selesai."
echo "[*] Jalankan server Azura dengan perintah:"
echo "    python3 ~/azura.py"
echo "[*] Lalu buka aplikasi Azura di HP."
echo "=============================================="
