/*
 * ============================================================
 *  ShabdaSpecs — ESP32 Firmware
 * ============================================================
 *  Wearable assistive hearing glasses with real-time Nepali
 *  subtitles. This sketch runs on the ESP32 and handles:
 *
 *  1. INMP441 I2S microphone capture (stereo, 16 kHz)
 *  2. Streaming raw PCM audio → Flutter app over TCP (port 3333)
 *  3. Receiving commands from Flutter over TCP (port 3334):
 *     - "T|<nepali text>\n"  → display on OLED
 *     - "D|L\n" or "D|R\n"  → show direction indicator
 *  4. SSD1306 128×64 OLED display with word-wrap
 *
 *  Protocol (fully compatible with Flutter app):
 *  ┌───────────────────────────────────────────────────────┐
 *  │  ESP32 ──TCP:3333──▶ Flutter   (interleaved int16    │
 *  │                                 L,R,L,R,... PCM)     │
 *  │  Flutter ──TCP:3334──▶ ESP32   (T|text  or  D|dir)   │
 *  └───────────────────────────────────────────────────────┘
 *
 *  Hardware:
 *  - ESP32 DevKit
 *  - INMP441 MEMS mic (I2S)
 *  - SSD1306 128×64 OLED (I2C)
 * ============================================================
 */

#include <WiFi.h>
#include <driver/i2s.h>
#include <U8g2lib.h>
#include <Wire.h>
#include "nepali_16.h"
#include "nepali_12.h"

// ================= WIFI CONFIG =================
const char* ssid       = "CoolioG";
const char* password   = "abcdefgh";
const char* phone_ip   = "10.97.10.113";  // phone hotspot gateway IP
const int   audio_port = 3333;            // ESP32 connects TO Flutter (audio)
WiFiClient  audioClient;                  // for sending audio to Flutter

// Flutter connects TO ESP32 (commands: text + direction)
WiFiServer  commandServer(3334);          // ESP32 listens on port 3334
WiFiClient  commandClient;                // accepted command connection

// ================= OLED CONFIG =================
// SSD1306 128×64, hardware I2C (SDA=21, SCL=22 on most ESP32 devkits)
U8G2_SSD1306_128X64_NONAME_F_HW_I2C u8g2(U8G2_R0, U8X8_PIN_NONE);

// ================= DISPLAY STATE =================
// Persistent storage so direction updates don't erase the subtitle
char currentDirection = 0;   // 'L', 'R', or 0 (none)
String lastSubtitle   = "";  // last received subtitle text

// ================= I2S MIC CONFIG (INMP441) =================
//  Pin mapping — DO NOT CHANGE without rewiring
#define I2S_MIC_SERIAL_CLOCK     GPIO_NUM_32  // BCLK
#define I2S_MIC_LEFT_RIGHT_CLOCK GPIO_NUM_25  // LRCL / WS
#define I2S_MIC_SERIAL_DATA      GPIO_NUM_33  // SD

#define SAMPLE_RATE        16000   // 16 kHz — matches Flutter WAV header
#define SAMPLE_BUFFER_SIZE 1024    // samples per I2S read

// ================= I2S SETTINGS =================
i2s_config_t i2s_config = {
  .mode                 = (i2s_mode_t)(I2S_MODE_MASTER | I2S_MODE_RX),
  .sample_rate          = SAMPLE_RATE,
  .bits_per_sample      = I2S_BITS_PER_SAMPLE_32BIT,
  .channel_format       = I2S_CHANNEL_FMT_RIGHT_LEFT,
  .communication_format = I2S_COMM_FORMAT_I2S_MSB,
  .intr_alloc_flags     = ESP_INTR_FLAG_LEVEL1,
  .dma_buf_count        = 8,
  .dma_buf_len          = SAMPLE_BUFFER_SIZE,
  .use_apll             = false,
  .tx_desc_auto_clear   = false,
  .fixed_mclk           = 0
};

i2s_pin_config_t i2s_mic_pins = {
  .bck_io_num   = I2S_MIC_SERIAL_CLOCK,
  .ws_io_num    = I2S_MIC_LEFT_RIGHT_CLOCK,
  .data_out_num = I2S_PIN_NO_CHANGE,
  .data_in_num  = I2S_MIC_SERIAL_DATA
};

// ================= BUFFERS =================
int32_t sample_buffer_32[SAMPLE_BUFFER_SIZE];
int16_t sample_buffer_16[SAMPLE_BUFFER_SIZE];

// ================= HELPERS =================

/// Clamp a 32-bit value into the int16 range [-32768, 32767].
inline int16_t clamp16(int32_t val) {
  if (val >  32767) return  32767;
  if (val < -32768) return -32768;
  return (int16_t)val;
}

// ================= WIFI CONNECT =================
void connectWiFi() {
  if (WiFi.status() == WL_CONNECTED) return;

  Serial.println("Connecting to WiFi...");
  WiFi.begin(ssid, password);

  int attempts = 0;
  while (WiFi.status() != WL_CONNECTED && attempts < 20) {
    delay(500);
    Serial.print(".");
    attempts++;
  }

  if (WiFi.status() == WL_CONNECTED) {
    Serial.println("\nWiFi Connected!");
    Serial.print("ESP32 IP: ");
    Serial.println(WiFi.localIP());
    Serial.print("Gateway IP (phone): ");
    Serial.println(WiFi.gatewayIP());
  } else {
    Serial.println("\nWiFi Failed!");
  }
}

// ================= OLED: FULL REFRESH =================
/// Redraws the ENTIRE OLED: direction indicator + subtitle text.
/// Called whenever direction OR text changes — prevents the "flash"
/// bug where a direction update would wipe the subtitle.
void refreshOLED() {
  u8g2.clearBuffer();

  // ── Direction indicator (top-left corner) ──
  if (currentDirection == 'L') {
    u8g2.setFont(nepali_16);
    u8g2.drawUTF8(0, 14, "\xe0\xa4\xac");  // ब (बायाँ = left)
  } else if (currentDirection == 'R') {
    u8g2.setFont(nepali_12);
    u8g2.drawUTF8(0, 14, "\xe0\xa4\xa6");  // द (दायाँ = right)
  }

  // ── Subtitle text (below direction indicator) ──
  if (lastSubtitle.length() > 0) {
    // Use nepali_12 for Devanagari subtitle rendering
    // (u8g2_font_6x10_tf is ASCII-only and cannot render Nepali!)
    u8g2.setFont(nepali_12);

    // UTF-8 aware word-wrap for Devanagari text.
    // Devanagari chars are 3 bytes each in UTF-8, so we can't use
    // String.length() (which counts bytes) for line-width calculation.
    // Instead, we measure pixel width using u8g2.getUTF8Width().
    unsigned int maxLinePixels = 128; // OLED width in pixels
    int lineHeight = 14;             // pixel height for nepali_12
    int y = 30;                      // start below direction indicator
    String remaining = lastSubtitle;

    while (remaining.length() > 0 && y <= 64) {
      // Find how many chars fit in one line by measuring pixel width
      String line = "";
      String lastGoodLine = "";
      unsigned int byteIdx = 0;

      while (byteIdx < remaining.length()) {
        // Get next UTF-8 character (1-4 bytes)
        uint8_t ch = (uint8_t)remaining[byteIdx];
        unsigned int charBytes = 1;
        if      (ch >= 0xF0) charBytes = 4;
        else if (ch >= 0xE0) charBytes = 3;
        else if (ch >= 0xC0) charBytes = 2;

        String nextChar = remaining.substring(byteIdx, byteIdx + charBytes);
        String testLine = line + nextChar;

        // Check if this line still fits on screen
        if (u8g2.getUTF8Width(testLine.c_str()) > maxLinePixels) {
          break; // line is full
        }

        line = testLine;

        // Remember last word-boundary position for clean wrapping
        if (nextChar == " ") {
          lastGoodLine = line;
        }

        byteIdx += charBytes;
      }

      // If we broke mid-word and there was a space, wrap at the space
      if (byteIdx < remaining.length() && lastGoodLine.length() > 0) {
        line = lastGoodLine;
        byteIdx = lastGoodLine.length();
      }

      u8g2.drawUTF8(0, y, line.c_str());
      y += lineHeight;

      // Skip any leading space on the next line
      if (byteIdx < remaining.length() && remaining[byteIdx] == ' ') {
        byteIdx++;
      }
      remaining = remaining.substring(byteIdx);
    }
  }

  u8g2.sendBuffer();
}

// ================= AUDIO: CONNECT TO FLUTTER =================
/// Attempt to connect to the Flutter audio server (port 3333).
/// Returns true if connected, false otherwise.
bool connectAudioServer() {
  if (audioClient.connected()) return true;

  Serial.println("Connecting to Flutter audio server...");
  if (audioClient.connect(phone_ip, audio_port)) {
    Serial.println("Audio connected to Flutter!");
    return true;
  }

  Serial.println("Audio connect failed.");
  return false;
}

// ================= COMMANDS: ACCEPT FLUTTER CONNECTION =================
/// Accept incoming Flutter command connection on port 3334 (if not already connected).
void acceptCommandClient() {
  if (commandClient.connected()) return;

  WiFiClient newClient = commandServer.available();
  if (newClient) {
    commandClient = newClient;
    Serial.println("Flutter command client connected!");
  }
}

// ================= COMMANDS: PROCESS INCOMING =================
/// Read all pending commands from Flutter.
/// Protocol:
///   "T|<nepali text>\n"  → show on OLED
///   "D|L\n" or "D|R\n"  → update direction indicator
void processCommands() {
  while (commandClient.connected() && commandClient.available()) {
    String incoming = commandClient.readStringUntil('\n');
    incoming.trim();

    if (incoming.length() < 2) continue;

    // Direction command: D|L or D|R
    if (incoming.startsWith("D|")) {
      char dir = incoming.charAt(2);
      if (dir == 'L' || dir == 'R') {
        currentDirection = dir;
        Serial.printf("Direction: %c\n", dir);
        refreshOLED(); // redraw everything (direction + subtitle preserved)
      }
    }

    // Subtitle text from Groq Whisper: T|<text>
    else if (incoming.startsWith("T|")) {
      lastSubtitle = incoming.substring(2);
      Serial.println("Text: " + lastSubtitle);
      refreshOLED(); // redraw everything (subtitle + direction preserved)
    }
  }
}

// ================= AUDIO: READ MIC & SEND =================
/// Read one buffer of I2S samples, convert 32→16 bit, and
/// send interleaved [L,R,L,R,...] int16 PCM over TCP.
void readAndSendAudio() {
  size_t bytes_read;
  esp_err_t result = i2s_read(
    I2S_NUM_0,
    sample_buffer_32,
    SAMPLE_BUFFER_SIZE * sizeof(int32_t),
    &bytes_read,
    portMAX_DELAY
  );

  if (result != ESP_OK) {
    Serial.printf("I2S read error: %d\n", result);
    return;
  }

  if (bytes_read > 0) {
    int samples_read = bytes_read / sizeof(int32_t);

    // INMP441 outputs 24-bit data left-justified in 32-bit frame.
    // Shift right 8 bits to get the 24-bit value, then clamp to int16.
    for (int i = 0; i < samples_read; i++) {
      sample_buffer_16[i] = clamp16(sample_buffer_32[i] >> 8);
    }

    // Send interleaved stereo int16 PCM to Flutter.
    // Flutter's AudioServer splits this into left[] and right[].
    audioClient.write(
      (uint8_t*)sample_buffer_16,
      samples_read * sizeof(int16_t)
    );
  }
}

// ================= SETUP =================
void setup() {
  Serial.begin(115200);
  Serial.println("ShabdaSpecs ESP32 Starting...");

  // WiFi
  connectWiFi();

  // Command server on port 3334
  // Flutter will connect here to send text + direction commands
  commandServer.begin();
  Serial.println("Command server started on port 3334");

  // OLED init
  u8g2.begin();
  u8g2.clearBuffer();
  u8g2.setFont(u8g2_font_6x10_tf);
  u8g2.drawStr(0, 30, "ShabdaSpecs Ready");
  u8g2.sendBuffer();

  // I2S mic init
  esp_err_t err = i2s_driver_install(I2S_NUM_0, &i2s_config, 0, NULL);
  if (err != ESP_OK) {
    Serial.printf("I2S install failed: %d\n", err);
    return;
  }
  err = i2s_set_pin(I2S_NUM_0, &i2s_mic_pins);
  if (err != ESP_OK) {
    Serial.printf("I2S set pin failed: %d\n", err);
    return;
  }
  i2s_zero_dma_buffer(I2S_NUM_0);

  Serial.println("System Ready");
}

// ================= LOOP =================
void loop() {
  // ── WiFi watchdog ──
  if (WiFi.status() != WL_CONNECTED) {
    connectWiFi();
    delay(1000);
    return;
  }

  // ── Audio: connect to Flutter audio server on port 3333 ──
  if (!connectAudioServer()) {
    delay(2000);
    return;
  }

  // ── Commands: accept Flutter connection on port 3334 ──
  acceptCommandClient();

  // ── Read I2S mic and stream audio to Flutter ──
  readAndSendAudio();

  // ── Process incoming commands from Flutter ──
  processCommands();
}
