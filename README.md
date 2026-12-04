# 🛡️ ESP32 Honeypot with Pipedream & Google Sheets Logging

[![Platform](https://img.shields.io/badge/platform-ESP32--WROOM--32D-blue?logo=espressif)](https://www.espressif.com/)
[![Flasher](https://img.shields.io/badge/flash%20with-ESPTerminator-orange)](https://espterminator.com)
[![Automation](https://img.shields.io/badge/automation-Pipedream-green)](https://pipedream.com/)
[![Logging](https://img.shields.io/badge/logging-Google%20Sheets-34A853?logo=googlesheets&logoColor=white)](https://sheets.google.com/)
[![Type](https://img.shields.io/badge/honeypot-low--interaction-lightgrey)](#-what-is-a-honeypot)

A tiny, low-cost **network honeypot** that lives on a **~$5 ESP32** microcontroller. It pretends to be a set of common network services (SSH, Telnet, FTP, RDP, SMB, and more), waits for someone to poke at them, and instantly logs **who connected, to which port, and what they typed** into a **Google Sheet** through a **Pipedream** webhook.

No server, no Raspberry Pi, no monitoring stack. Just flash, configure from your phone, and watch the logs roll in.

---

## 📑 Table of Contents

- [What is a Honeypot?](#-what-is-a-honeypot)
- [Why an ESP32?](#-why-an-esp32)
- [How It Works](#-how-it-works)
- [Decoy Ports](#-decoy-ports)
- [Hardware & Prerequisites](#-hardware--prerequisites)
- [Step 1: Flash the Firmware](#-step-1-flash-the-honeypot-firmware)
- [Step 2: Prepare Google Sheets & Pipedream](#-step-2-prepare-google-sheets--pipedream-webhook)
- [Step 3: Configure via Captive Portal](#-step-3-configure-the-esp32-via-captive-portal)
- [Step 4: Parse & Log Alerts](#-step-4-parse--log-alerts-to-google-sheets)
- [Step 5: Test It](#-step-5-testing--triggering-alerts)
- [Security & Safe Deployment](#-security--safe-deployment)
- [Troubleshooting](#-troubleshooting)
- [Ideas & Roadmap](#-ideas--roadmap)
- [FAQ](#-faq)
- [Repository Structure](#-repository-structure)
- [Disclaimer](#-disclaimer)
- [Author & Contact](#author--contact)

---

## 🍯 What is a Honeypot?

A **honeypot** is a decoy system that exists only to be attacked. It has no real data and no real users, so **any connection to it is suspicious by definition**. That makes it one of the cleanest early-warning signals in network security: there are almost no false positives.

Security teams use honeypots to:

| Goal | How a honeypot helps |
| :--- | :--- |
| 🚨 **Detect intruders early** | A device scanning your LAN or probing "fake" services is a strong sign of compromise or a rogue device. |
| 🔎 **Understand attacker behaviour** | See which ports are probed and which usernames, commands, or payloads are tried first. |
| 🧭 **Distract and slow attackers** | Time spent on a decoy is time not spent on real assets. |
| 🎓 **Learn and research** | A safe, hands-on way to study scanning and brute-force traffic. |

### Interaction levels

| Level | What it does | Example |
| :--- | :--- | :--- |
| **Low-interaction** | Opens ports, accepts connections, records the first bytes. No real service behind it. | ✅ **This project** |
| **Medium-interaction** | Emulates parts of a protocol (fake login prompts, banners). | Cowrie, Dionaea |
| **High-interaction** | A real OS or service that attackers can fully interact with. | Full honeypot VMs |

This project is **low-interaction**: it is safe by design because there is nothing real to compromise. It only *listens and reports*.

---

## 💡 Why an ESP32?

- 💸 **Cheap**: a board costs a few dollars.
- 🔌 **Tiny and silent**: USB-powered, always on, easy to hide on any network.
- 📶 **Built-in Wi-Fi**: no Ethernet cable or extra adapter needed.
- 🧩 **No OS to patch or harden**: the attack surface is a few lines of firmware.
- 🧪 **Great for learning**: combines embedded systems, networking, and cloud automation in one project.

---

## ⚙️ How It Works

### Big picture

```mermaid
flowchart LR
    A["🕵️ Attacker or scanner<br/>on the same network"] -->|"TCP connect + payload"| B["📟 ESP32 honeypot<br/>decoy ports"]
    B -->|"HTTPS POST<br/>JSON alert"| C["🔗 Pipedream webhook"]
    C --> D["🧩 Parse alert<br/>regex / code step"]
    D --> E[("📊 Google Sheets<br/>HoneyPot Logs")]
    E -.->|"review and analyse"| F["👤 You"]
```

### Lifecycle of a single alert

```mermaid
sequenceDiagram
    autonumber
    participant X as Attacker / Test client
    participant E as ESP32 honeypot
    participant P as Pipedream
    participant G as Google Sheets

    X->>E: TCP connect to decoy port (e.g. 22)
    X->>E: Sends payload ("admin\r\n")
    Note over E: Waits briefly for data / newline,<br/>then captures IP, port, command
    E->>P: HTTP POST {"content": "...IP, Port, Command..."}
    P->>P: Extract Source IP, Port, Command
    P->>G: Append row (Timestamp, IP, Port, Command)
    P-->>E: 200 OK
    Note over G: New row appears in "HoneyPot Logs"
```

### Device setup flow

```mermaid
flowchart TD
    S1["1️⃣ Flash firmware<br/>ESPTerminator + BOOT button"] --> S2["2️⃣ ESP32 boots in setup mode<br/>Wi-Fi AP: HoneypotConfig"]
    S2 --> S3["3️⃣ Open http://192.168.4.1<br/>captive portal"]
    S3 --> S4["4️⃣ Enter your Wi-Fi + Pipedream URL"]
    S4 --> S5["5️⃣ ESP32 reboots and joins your Wi-Fi"]
    S5 --> S6["6️⃣ Honeypot active<br/>decoy ports listening"]
    S6 --> S7["7️⃣ Alerts flow to Google Sheets"]
```

### Alert payload

Each captured event is sent as a small JSON body:

```json
{
  "content": "📡 **Honeypot**\n🔍 IP: <CLIENT_IP>\n📌 Port: 22\n💻 Command: admin\n__________________________"
}
```

---

## 🎯 Decoy Ports

These are the ports the honeypot listens on once it joins your Wi-Fi. They mimic services that scanners and bots look for first.

| Port | Service | Why attackers probe it |
| :---: | :--- | :--- |
| 21 | FTP | Anonymous or weak-credential file access |
| 22 | SSH | Brute-force logins, the most commonly attacked port |
| 23 | Telnet | Legacy remote access, a favourite of IoT botnets |
| 25 | SMTP | Open relay and spam abuse |
| 53 | DNS | Recon and amplification abuse |
| 110 | POP3 | Mail credential guessing |
| 143 | IMAP | Mail credential guessing |
| 443 | HTTPS | Web service and vulnerability scanning |
| 445 | SMB | File-sharing exploits and worm propagation |
| 3306 | MySQL | Exposed database access |
| 3389 | RDP | Remote desktop brute force |
| 5900 | VNC | Weak or no-password remote desktops |
| 8080 | HTTP (alt) | Admin panels and proxies |

---

## 🛠️ Hardware & Prerequisites

1. **Microcontroller**
   - **ESP32-WROOM-32D** dev board + a USB cable that supports **data** (not power-only).
2. **Firmware options**
   - **Option A: Web flasher.** [ESPTerminator](https://espterminator.com) is a browser-based flasher with community firmwares (needs a Chromium browser such as Chrome, Edge, or Brave with Web Serial).
   - **Option B: Local binary.** Use the pre-built file in [`firmware/`](./firmware/) with `esptool.py` or any ESP web tool for offline flashing.
3. **Accounts**
   - A free **[Pipedream](https://pipedream.com/)** account.
   - A **Google account** with Google Sheets.
4. **Network**
   - A **2.4 GHz** Wi-Fi network (the ESP32 does not support 5 GHz).
5. **Testing tools** (on the same Wi-Fi)
   - **macOS / Linux:** `python3` or `nc` (Netcat)
   - **Windows:** PowerShell or `curl`

---

## ⚡ Step 1: Flash the HoneyPot Firmware

1. Connect the ESP32 to your computer via USB.
2. Open **<https://espterminator.com>** in Chrome, Edge, or Brave.
3. Select the **ESP32** platform and choose the **HoneyPot** firmware (or load the `.bin` from [`firmware/`](./firmware/) if flashing manually).
4. **Hold the `BOOT` button** on the board, click **Connect**, and choose the board's port (`COMx` on Windows, `/dev/cu.usbserial-*` on macOS).
5. When the chip is detected, release `BOOT`.
6. Click **Flash / Install** and wait for `100%` and an automatic reboot.

---

## 🔗 Step 2: Prepare Google Sheets & Pipedream Webhook

Create the destination **before** configuring the device.

### 2A. Google Sheets

1. Create a spreadsheet named **`HoneyPot Logs`**.
2. In `Sheet1`, add these headers in **Row 1**:

   | A | B | C | D |
   | :--- | :--- | :--- | :--- |
   | `Timestamp` | `Source IP` | `Port` | `Command` |

### 2B. Pipedream HTTP trigger

1. Log into [Pipedream](https://pipedream.com/) and create a workflow named **`HoneyPot Trigger`**.
2. Add an **HTTP / Webhook Requests** trigger and copy the endpoint URL:

   ```text
   https://<YOUR_ENDPOINT_ID>.m.pipedream.net/
   ```

> 🔐 **Treat this URL like a password.** Anyone who has it can send fake rows into your sheet. Never commit it to GitHub or paste it in screenshots.

---

## 📶 Step 3: Configure the ESP32 via Captive Portal

After flashing, the ESP32 starts in **setup mode** and broadcasts its own Wi-Fi network.

1. On your phone or laptop, connect to:
   - **SSID:** `HoneypotConfig`
   - **Password:** `HoneypotConfig123` *(case-sensitive)*
2. Open **<http://192.168.4.1>** in a browser.
3. Fill in the portal:
   - **Wi-Fi SSID & Password:** your local **2.4 GHz** network.
   - **Webhook URL:** your Pipedream endpoint.
4. Save. The ESP32 reboots, joins your Wi-Fi, gets a local IP (e.g. `<ESP32_LOCAL_IP>`), and enables the [decoy ports](#-decoy-ports).

### Serial monitor output (`115200` baud)

```text
[~] Connecting to Wi-Fi: <YOUR_WIFI_SSID>
[+] Connected. IP: <ESP32_LOCAL_IP>
[+] Honeypot port enabled: 21
[+] Honeypot port enabled: 22
...
[+] Honeypot port enabled: 8080
```

---

## 📊 Step 4: Parse & Log Alerts to Google Sheets

The ESP32 sends one text block in `body.content`. You need to split it into four columns. There are two ways to do it.

### Method A: Built-in Google Sheets step (no code)

1. Click **`+`** under the trigger and choose **Google Sheets → Add Single Row**.
2. Connect your Google account, then pick:
   - **Spreadsheet:** `HoneyPot Logs`
   - **Worksheet:** `Sheet1`
3. In **Values**, add **four separate items** (one per column):

   | Column | Expression |
   | :--- | :--- |
   | `Timestamp` | `{{steps.trigger.context.ts}}` |
   | `Source IP` | `{{steps.trigger.event.body.content.match(/IP:\s*([^\n]+)/)[1]}}` |
   | `Port` | `{{steps.trigger.event.body.content.match(/Port:\s*([^\n]+)/)[1]}}` |
   | `Command` | `{{steps.trigger.event.body.content.match(/Command:\s*([^\n]+)/)[1]}}` |

   Null-safe variant (avoids errors on non-ESP32 test events):

   ```javascript
   {{(steps.trigger.event?.body?.content ?? '').match(/IP:\s*([^\n]+)/)?.[1] ?? ''}}
   ```

### Method B: One Node.js code step (cleaner, more robust)

Add a **Run Node.js code** step after the trigger, then feed its outputs into **Add Single Row**:

```javascript
export default defineComponent({
  async run({ steps, $ }) {
    const content = steps.trigger.event?.body?.content ?? "";
    const grab = (label) =>
      (content.match(new RegExp(`${label}:\\s*([^\\n]+)`)) ?? [])[1]?.trim() ?? "";

    // Ignore requests that don't look like honeypot alerts
    if (!content.includes("Honeypot")) {
      return $.flow.exit("Not a honeypot alert");
    }

    return {
      timestamp: steps.trigger.context.ts,
      ip: grab("IP"),
      port: grab("Port"),
      command: grab("Command"),
    };
  },
});
```

Then map the Values to `{{steps.<your_code_step>.$return_value.timestamp}}`, `.ip`, `.port`, and `.command`.

> ✅ Method B parses once, trims whitespace, filters junk requests, and is far easier to extend later (geo-lookup, severity tags, notifications).

### Finish

4. Click **Test** with a **real** ESP32 event and confirm columns A to D populate.
5. Click **Deploy** (top right). Workflows left in **Draft** will not run on live events.

---

## 🧪 Step 5: Testing & Triggering Alerts

> **Why `nc -zv` alone may not fire a webhook:** it opens and instantly closes the connection without sending data. The firmware waits briefly for a payload ending in `\r\n` before it logs the command. Send a short string and pause ~300 ms before closing.

### macOS / Linux

**Option A: Python (recommended)**

```bash
python3 -c 'import socket, time; s = socket.create_connection(("<ESP32_LOCAL_IP>", 22), timeout=3); s.sendall(b"admin\r\n"); time.sleep(0.3); s.close()'
```

**Option B: Netcat**

```bash
printf "admin\r\n" | nc -w 1 <ESP32_LOCAL_IP> 22
```

### Windows PowerShell

```powershell
$client = New-Object System.Net.Sockets.TcpClient("<ESP32_LOCAL_IP>", 22)
$stream = $client.GetStream()
$writer = New-Object System.IO.StreamWriter($stream)
$writer.WriteLine("admin")
$writer.Flush()
Start-Sleep -Milliseconds 300
$writer.Close()
$client.Close()
```

### What success looks like

| Where | Expected result |
| :--- | :--- |
| **ESP32 serial monitor** (`115200`) | `IP: <CLIENT_IP> \| Port: 22 \| CMD: admin` |
| **Pipedream → Events** | A `200 OK` `POST /` execution |
| **Google Sheets** | New row: timestamp, `<CLIENT_IP>`, `22`, `admin` |

### Sample log

| Timestamp | Source IP | Port | Command |
| :--- | :--- | :--- | :--- |
| 2026-01-15T10:42:07Z | 192.168.1.58 | 22 | admin |
| 2026-01-15T10:42:31Z | 192.168.1.58 | 23 | root |
| 2026-01-15T10:43:02Z | 192.168.1.77 | 3389 | GET / HTTP/1.1 |

*(Illustrative example data.)*

---

## 🔒 Security & Safe Deployment

A honeypot is meant to attract bad traffic, so deploy it deliberately.

- 🏠 **Keep it on your LAN.** Do **not** port-forward the ESP32 to the public internet unless you understand the risk and have isolated it.
- 🧱 **Use an isolated network** (guest Wi-Fi or a separate VLAN) so the device cannot reach your real machines.
- 🔑 **Change defaults where possible.** The setup AP password is public in this README, so only leave the board in setup mode on trusted premises.
- 🔐 **Protect the webhook URL.** Treat it as a secret and rotate it (create a new trigger) if it leaks.
- 🧹 **Never reuse real credentials** on any network the honeypot sits on, and never put real data on the device.
- ⚖️ **Stay legal.** Only deploy on networks you own or have explicit permission to monitor.
- 📦 **Privacy:** logs may contain attacker-supplied text and IP addresses. Store them responsibly and avoid sharing them publicly unredacted.

---

## 🔧 Troubleshooting

| Symptom | Cause | Fix |
| :--- | :--- | :--- |
| ESPTerminator can't connect or detect the board | Not in bootloader mode, wrong port, or charge-only cable | Hold **`BOOT`** while clicking **Connect**, pick the correct port, and try a data-capable USB cable |
| Web flasher doesn't show any ports | Browser lacks Web Serial or driver missing | Use Chrome/Edge/Brave; install the CP210x or CH340 USB driver for your board |
| `HoneypotConfig` Wi-Fi not visible | Board still booting, or already configured | Power-cycle, or re-flash to reset portal settings |
| ESP32 never joins your Wi-Fi | Wrong password, or a 5 GHz-only network | Use a **2.4 GHz** SSID and re-check credentials |
| `TypeError: Cannot read properties of undefined (reading 'match')` | Built-in test event (`{"test":"event"}`) selected | Select a real `ESP32HTTPClient` event or use the null-safe expression |
| Whole array lands in cell A2 | Values entered as one stringified array | Add each `{{...}}` as its own item in **Values** |
| `nc -zv` connects but no webhook fires | Socket closed before any data was read | Send a payload ending in `\r\n` and wait ~300 ms |
| Workflow stops logging after edits | Workflow left in **Draft** | Click **Deploy** in Pipedream |
| Rows stop appearing after a long time | Pipedream free-tier limits or disconnected Google account | Check the Pipedream usage page and reconnect Google Sheets |

---

## 🗺️ Ideas & Roadmap

Possible enhancements (contributions welcome):

- [ ] 📲 Instant alerts to **Telegram / Discord / Slack / email** from the same Pipedream workflow
- [ ] 🌍 **IP enrichment** (reverse DNS, geolocation, reputation) as an extra Pipedream step
- [ ] 🏷️ Add a **Service** column (SSH, Telnet, RDP...) derived from the port number
- [ ] 📈 A **Google Sheets dashboard** (charts for top ports, top source IPs, hits per hour)
- [ ] 🔁 **Rate-limiting / de-duplication** so port scans don't flood the sheet
- [ ] 🎭 Fake **service banners** for a more convincing decoy
- [ ] 🔋 Battery or PoE-style always-on deployment notes
- [ ] 🧾 Custom firmware source and build instructions (PlatformIO / Arduino)

---

## ❓ FAQ

**Is this safe to run on my home network?**
Yes. It is low-interaction and runs no real services. Still, follow the [safe deployment](#-security--safe-deployment) tips.

**Will it catch real hackers on the internet?**
Not unless you expose it publicly, which is **not recommended**. Its best use is catching scans, worms, and rogue devices **inside your own network**.

**Can I use something other than Google Sheets?**
Yes. Pipedream can forward the same parsed data to Airtable, Notion, a database, Slack, and more.

**Does it work with other ESP32 boards?**
Likely, but this guide is tested on the **ESP32-WROOM-32D**.

**Why did my own device trigger an alert?**
Network scanners, smart-home hubs, and vulnerability tools probe open ports. That is exactly what the honeypot is for, so check the source IP.

---

## 📂 Repository Structure

```text
esp32-honeypot-logger/
├── README.md                   # End-to-end setup & reference guide
├── firmware/
│   └── esp32_honeypot.bin      # Pre-built HoneyPot firmware for manual flashing
├── scripts/
│   ├── test_trigger.py         # Cross-platform Python socket probe
│   └── test_trigger.ps1        # Windows PowerShell socket probe
└── docs/                       # (suggested) screenshots: portal, Pipedream workflow, sheet
```

---

## ⚠️ Disclaimer

This project is for **education, research, and defensive monitoring on networks you own or are authorised to test**. The author is not responsible for misuse or for any damage resulting from deployment.

---

## Author & Contact

**Kunal Pal**

- **GitHub:** [@Kunal70616c](https://github.com/Kunal70616c/)
- **LinkedIn:** [linkedin.com/in/kunal70616c](https://www.linkedin.com/in/kunal70616c/)
- **Email:** `kunal.cs.dev@outlook.com`

Found a bug or have an idea? Open an issue or a pull request. If this project helped you, consider giving it a ⭐!
