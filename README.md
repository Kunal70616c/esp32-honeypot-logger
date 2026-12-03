# 🛡️ ESP32-WROOM-32D Honeypot with Pipedream & Google Sheets Logging

An end-to-end network honeypot built on the **ESP32-WROOM-32D** microcontroller and flashed via **[ESPTerminator](https://espterminator.com)**. Once configured through its built-in Wi-Fi captive portal, the ESP32 listens across common decoy service ports, captures connection attempts and payload commands, and automatically logs structured alerts into **Google Sheets** via a **Pipedream** webhook workflow.

---

## 📋 End-to-End Architecture

```text
[1. Flash Firmware]  ESP32-WROOM-32D ◄── USB + BOOT button ── ESPTerminator (espterminator.com)
         │
         ▼
[2. Captive Portal]  Connect to Wi-Fi "HoneypotConfig" (Pass: HoneypotConfig123) ──► http://192.168.4.1
         │           Configure target Wi-Fi + Pipedream Webhook URL
         ▼
[3. Active Honeypot] ESP32 joins local Wi-Fi & listens on decoy ports (21, 22, 23, 8080, etc.)
         │
         ▼
[4. Alert Pipeline]  Attacker / Test Client ──► ESP32 ──► HTTP POST to Pipedream Webhook
                                                                 │
                                                                 ▼
                                               Regex Parsing ──► Google Sheets ("HoneyPot Logs")
```

---

## 🛠️ Hardware & Prerequisites

1. **Microcontroller:**
   * **ESP32-WROOM-32D** development board + USB data cable (ensure it supports data transfer, not power-only).
2. **Flashing & Firmware Options:**
   * **Option A (Direct Web Flasher):** **[ESPTerminator](https://espterminator.com)** — Browser-based web flasher with built-in community custom firmwares (requires a Chromium browser like Chrome, Edge, or Brave with Web Serial support).
   * **Option B (Local `.bin` File in This Repo):** Download the pre-built firmware binary from the [`firmware/`](./firmware/) folder of this repository if you want to flash it offline or via `esptool.py` / ESP Web Tool.
3. **Cloud & Automation Accounts:**
   * A **Pipedream** account (free tier works).
   * A **Google Account** with **Google Sheets** access.
4. **Testing Tools (on the same local Wi-Fi network):**
   * **macOS / Linux:** `python3` or `nc` (Netcat)
   * **Windows:** PowerShell (`System.Net.Sockets.TcpClient`) or `curl`

---

## ⚡ Step 1: Flash the HoneyPot Firmware via ESPTerminator

1. Connect the **ESP32-WROOM-32D** to your computer via USB.
2. Open **[https://espterminator.com](https://espterminator.com)** in Chrome or Edge.
3. Select the **ESP32** platform and choose the **HoneyPot** custom firmware from the list (or load the `.bin` file from [`firmware/`](./firmware/) if flashing manually).
4. **Hold down the `BOOT` button** on the ESP32-WROOM-32D board, click **Connect** on the web flasher, and select your board's **COM port** (Windows) or `/dev/cu.usbserial-*` (macOS).
5. Once ESPTerminator auto-detects the chip, release the `BOOT` button.
6. Click **Flash / Install** and wait until the progress reaches `100%` and the ESP32 reboots.

---

## 🔗 Step 2: Prepare Google Sheets & Pipedream Webhook

Before configuring the ESP32's captive portal, create the webhook endpoint that the device will send alerts to.

### 2A. Set Up Google Sheets
1. Create a new spreadsheet in Google Drive named **`HoneyPot Logs`**.
2. In the first tab (e.g., `Sheet1`), add the following column headers in **Row 1**:
   * **Column A:** `Timestamp`
   * **Column B:** `Source IP`
   * **Column C:** `Port`
   * **Column D:** `Command`

### 2B. Create the Pipedream HTTP Trigger
1. Log into [Pipedream](https://pipedream.com/) and create a new workflow named **`HoneyPot Trigger`**.
2. Add an **HTTP / Webhook Requests** trigger and copy the generated endpoint URL:
   ```text
   https://<YOUR_ENDPOINT_ID>.m.pipedream.net/
   ```

---

## 📶 Step 3: Configure the ESP32 via Captive Portal

After flashing completes, the ESP32 boots into setup mode and broadcasts its own Wi-Fi access point:

1. On your phone or computer, open Wi-Fi settings and connect to the network broadcast by the ESP32:
   * **Wi-Fi SSID:** `HoneypotConfig`
   * **Default Password:** `HoneypotConfig123` *(case-sensitive: capital `H`, `P`, and `C`)*
2. Once connected, open a browser and navigate to the configuration portal IP:
   * **Portal URL:** `http://192.168.4.1`
3. Inside the web portal, configure:
   * **Target Wi-Fi SSID & Password:** Enter your local 2.4 GHz Wi-Fi credentials (`<YOUR_WIFI_SSID>` / `<YOUR_WIFI_PASSWORD>`) so the ESP32 can reach the internet.
   * **Webhook URL:** Paste your Pipedream URL (`https://<YOUR_ENDPOINT_ID>.m.pipedream.net/`).
4. Save the settings. The ESP32 will reboot, join your local Wi-Fi, obtain a local IP address (e.g., `<ESP32_LOCAL_IP>`), and open its decoy honeypot ports (`21, 22, 23, 25, 53, 110, 143, 443, 445, 3306, 3389, 5900, 8080`).

### ESP32 Serial Monitor Output (`115200` baud)
```text
[~] Connecting to Wi-Fi: <YOUR_WIFI_SSID>
[+] Connected. IP: <ESP32_LOCAL_IP>
[+] Honeypot port enabled: 21
[+] Honeypot port enabled: 22
...
[+] Honeypot port enabled: 8080
```

---

## 📊 Step 4: Parse & Log Alerts in Pipedream to Google Sheets

When an intrusion or probe occurs, the ESP32 sends an HTTP `POST` request containing a formatted text block inside `body.content`:

```json
{
  "content": "📡 **Honeypot**\n🔍 IP: <CLIENT_IP>\n📌 Port: 22\n💻 Command: admin\n__________________________"
}
```

To split this single text block into separate columns in Google Sheets:

1. In Pipedream, click the **`+`** button below your `trigger` step and select **Google Sheets** → **Add Single Row**.
2. Connect your Google account and configure the fields:
   * **Spreadsheet ID:** Select **`HoneyPot Logs`**.
   * **Worksheet ID:** Select your target tab (e.g., `Sheet1`).
3. In the **Values** field, add **four separate array items** (one per column) using JavaScript `.match()` expressions:
   * **Item 1 (`Timestamp`):**
     ```javascript
     {{steps.trigger.context.ts}}
     ```
   * **Item 2 (`Source IP`):**
     ```javascript
     {{steps.trigger.event.body.content.match(/IP:\s*([^\n]+)/)[1]}}
     ```
   * **Item 3 (`Port`):**
     ```javascript
     {{steps.trigger.event.body.content.match(/Port:\s*([^\n]+)/)[1]}}
     ```
   * **Item 4 (`Command`):**
     ```javascript
     {{steps.trigger.event.body.content.match(/Command:\s*([^\n]+)/)[1]}}
     ```
   *(Optional null-safe expression if testing with non-ESP32 events)*:
   ```javascript
   {{(steps.trigger.event?.body?.content ?? '').match(/IP:\s*([^\n]+)/)?.[1] ?? ''}}
   ```
4. Click **Test** on a captured live ESP32 event to verify that **Columns A–D** populate cleanly.
5. Click **Deploy** in the top-right corner of Pipedream so incoming alerts run automatically.

---

## 🧪 Step 5: Testing & Triggering Alerts

> **Why `nc -zv` alone may not fire a webhook:**  
> Running `nc -zv <ESP32_LOCAL_IP> <PORT>` opens and immediately closes a TCP connection without sending payload bytes. The HoneyPot firmware waits briefly for incoming data/newline (`\r\n`) before logging the command and firing the webhook. Sending a test string with `\r\n` and a short `300ms` pause triggers the alert reliably.

### From macOS / Linux Terminal

**Option A — Python one-liner (Recommended):**
```bash
python3 -c 'import socket, time; s = socket.create_connection(("<ESP32_LOCAL_IP>", 22), timeout=3); s.sendall(b"admin\r\n"); time.sleep(0.3); s.close()'
```

**Option B — Netcat with payload & delay:**
```bash
printf "admin\r\n" | nc -w 1 <ESP32_LOCAL_IP> 22
```

### From Windows PowerShell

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

### Expected Verification Output
1. **ESP32 Serial Monitor (`115200` baud):**
   ```text
   IP: <CLIENT_IP> | Port: 22 | CMD: admin
   |Escaped admin\r\n
   ```
2. **Pipedream Live Events:** Displays a `200 OK` `POST /` workflow execution.
3. **Google Sheets (`HoneyPot Logs`):** Appends a new row with `Timestamp`, `<CLIENT_IP>`, `22`, and `admin`.

---

## 🔧 Troubleshooting Notes

| Symptom | Cause | Fix |
| :--- | :--- | :--- |
| ESPTerminator fails to connect or detect board | ESP32 is not in bootloader mode or wrong COM port selected. | Hold the **`BOOT`** button while clicking **Connect**, select the USB COM port, and release once detected. |
| Cannot find `HoneypotConfig` Wi-Fi | Board is still booting or already configured with Wi-Fi credentials. | Power-cycle the ESP32 or re-flash via ESPTerminator to reset captive portal settings. |
| `TypeError: Cannot read properties of undefined (reading 'match')` | A built-in Pipedream test event (`{"test": "event"}`) is selected instead of a live ESP32 event. | Select a real `ESP32HTTPClient` event in the trigger step, or use optional chaining (`?.`). |
| Entire array `["ts", "ip", ...]` appears in Cell A2 | Values were entered as a single stringified array rather than separate array elements. | Add each `{{...}}` expression as an individual item in the Pipedream **Values** list. |
| `nc -zv` shows connected, but no webhook fires | Socket closed before firmware read any data. | Send a payload string ending in `\r\n` with a `300ms` delay before closing the socket. |
| Workflow stops logging after edits | Workflow remained in **Draft** state. | Click **Deploy** in the top-right corner of Pipedream after making changes. |

---

## 📂 Repository Structure

```text
esp32-honeypot-logger/
├── README.md                   # Complete end-to-end setup & reference guide
├── firmware/
│   └── esp32_honeypot.bin      # Pre-built HoneyPot firmware binary for manual flashing
└── scripts/
    ├── test_trigger.py         # Cross-platform Python socket probe script
    └── test_trigger.ps1        # Windows PowerShell socket probe script
```
---

## Author & Contact

**Kunal Pal**

* **GitHub:** [@Kunal70616c](https://github.com/Kunal70616c/)
* **LinkedIn:** [linkedin.com/in/kunal70616c](https://www.linkedin.com/in/kunal70616c/)
* **Email:** `kunal.cs.dev@outlook.com`

Feel free to open an issue or reach out if you have questions or suggestions for improving this project!
