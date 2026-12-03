# Q2 — GitHub Pages website and network analysis

A hand-written static portfolio (no framework, no build step) used as the subject of the
network analysis: the page must be identifiable in a DNS query, an ICMP echo, a traceroute
and a TLS handshake, and it must be small enough that every resource is visible in a capture.

## Files

| File | Purpose |
|---|---|
| `index.html` | Semantic structure: hero, about, projects, skills, contact |
| `css/style.css` | Layout and theme with CSS custom properties |
| `js/config.js` | The only file with personal data — **edit this first** |
| `js/main.js` | Theme toggle, mobile nav, typing effect, project filter, scroll spy |
| `assets/favicon.svg` | Vector icon |
| `wireframe.png` | Layout schematic used in the report (not a screenshot) |

## Deploy

1. Edit `js/config.js`: `name`, `github`, `repo`, `site`, `deployed`.
2. Create a repository named `PAIZONG509.github.io` on GitHub.
3. Push this folder to it and enable Pages:

```bash
git init
git add index.html 404.html css js assets
git commit -m "Personal portfolio"
git branch -M main
git remote add origin https://github.com/PAIZONG509/PAIZONG509.github.io.git
git push -u origin main
# GitHub -> Settings -> Pages -> Source: Deploy from a branch -> main / (root) -> Save
```

4. Wait for the "Your site is live at …" banner, then open `https://PAIZONG509.github.io`
   and enable **Enforce HTTPS** in Settings → Pages.

## Network analysis to perform

Run these against the deployed URL and put the outputs in the report (§3.4–§3.8):

```bat
nslookup PAIZONG509.github.io
nslookup -type=AAAA PAIZONG509.github.io
ping -n 10 PAIZONG509.github.io
tracert -d PAIZONG509.github.io
```

In the browser: F12 → Network → tick "Disable cache" → reload, and record the timing
breakdown (DNS / initial connection / TLS / TTFB). Then capture the TLS handshake in
Wireshark with the filter `tcp.port == 443` (`tls.handshake.type == 1` shows the SNI and
ALPN values that prove the browser negotiated HTTP/2).

## Collecting the evidence in one run

After the site is live, run:

```powershell
powershell -ExecutionPolicy Bypass -File .\collect_network_evidence.ps1
```

It performs the DNS, ICMP, TCP-latency, HTTPS-phase and traceroute tests against
`paizong509.github.io`, prints everything, and saves a timestamped
`network_evidence/network_evidence_*.txt`. Those are the numbers for sections
3.4-3.7 of the report; the console output is also what the screenshots in
appendix C should show. ICMP is often filtered by GitHub's CDN - the script says
so explicitly and falls back to TCP connect timing, which always works.
