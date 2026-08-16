# ShabdaSpecs v1

### Nepali Speech-to-Text Smart Glasses — Initial Prototype

ShabdaSpecs is an assistive technology project designed to help deaf and hard-of-hearing users access spoken communication through **real-time Nepali speech captions** displayed on a wearable transparent OLED.

This repository contains the **first prototype (v1)** of the ShabdaSpecs system.

The v1 prototype was built to validate the complete **speech → transcription → wearable display** pipeline using a third-party speech recognition API. The custom Nepali ASR model developed in later versions is **not included in this public repository**.

---

## Project Overview

Communication can be difficult for deaf and hard-of-hearing individuals when real-time sign-language interpretation or transcription is unavailable.

ShabdaSpecs explores a wearable solution where spoken Nepali is converted into text and displayed directly in the user's field of view.

### Core idea

```text
             Speech
                │
                ▼
        ┌─────────────────┐
        │  Audio Capture  │
        │  Mobile Device  │
        └────────┬────────┘
                 │
                 ▼
        ┌─────────────────┐
        │ Speech-to-Text  │
        │   API (v1)      │
        └────────┬────────┘
                 │
                 ▼
          Nepali Text
                 │
                 ▼
        ┌─────────────────┐
        │  ESP32 / OLED   │
        │     Display     │
        └─────────────────┘
                 │
                 ▼
        Real-time Captions
```

---

## Version 1 Architecture

The first version focused on validating the system architecture rather than developing a proprietary speech recognition model.

The pipeline consisted of:

1. Capturing speech/audio
2. Sending the speech data to a speech recognition service
3. Receiving the Nepali transcription
4. Processing the returned text
5. Sending/displaying the text through the wearable system

For v1, speech recognition was provided through the **Sarvam AI API** rather than a locally trained ASR model.

This allowed the project to validate the end-to-end interaction between the application, speech recognition service, embedded hardware, and wearable display before investing in custom model development.

---

## Technology Stack

### Application

* Flutter
* Dart
* Android
* Cross-platform Flutter project structure

### Speech Recognition

* Sarvam AI speech recognition API
* Nepali speech-to-text

### Embedded System

* ESP32
* Arduino
* OLED display
* Wireless communication

### Development Tools

* Git
* GitHub
* Flutter SDK
* Arduino IDE

---

## Repository Structure

```text
shabdaspecsv1/
│
├── android/
├── ios/
├── linux/
├── macos/
├── windows/
├── web/
│
├── lib/
│   └── Flutter application source
│
├── arduino/
│   └── shabdaspecs_esp32/
│       └── ESP32 firmware
│
├── test/
│
├── pubspec.yaml
├── analysis_options.yaml
└── README.md
```

---

## Why v1 Used an External API

Developing a speech recognition model for a low-resource language such as Nepali requires:

* A sufficiently large speech dataset
* Audio preprocessing
* Text normalization
* Vocabulary preparation
* Model fine-tuning
* Training infrastructure
* Evaluation using appropriate speech recognition metrics
* Optimization for real-time inference

For the first prototype, the priority was different:

> **Can we build a working wearable system that captures speech, obtains Nepali transcription, and presents the transcription to the user?**

Using an external ASR API allowed the team to test this system-level question before developing a custom ASR pipeline.

This separation also made it possible to identify practical engineering challenges such as:

* Communication latency
* Audio transmission
* Network dependency
* Caption delivery
* Embedded display constraints
* Text readability
* Real-time interaction

---

## Evolution of ShabdaSpecs

ShabdaSpecs has evolved beyond this initial prototype.

### v1 — Prototype

```text
Audio
  ↓
Sarvam AI API
  ↓
Nepali Transcription
  ↓
Application
  ↓
ESP32 / OLED
```

The objective was to validate the end-to-end product concept.

### Later Development — Custom Nepali ASR

A subsequent version focuses on reducing dependency on third-party speech recognition services by developing a custom Nepali ASR pipeline.

The later work includes:

```text
Nepali Speech Dataset
        ↓
Audio Preprocessing
        ↓
16 kHz Resampling
        ↓
Text Normalization
        ↓
Vocabulary Preparation
        ↓
Wav2Vec2 / XLSR-53
        ↓
CTC Fine-tuning
        ↓
WER Evaluation
        ↓
Custom Nepali ASR
```

The implementation of the later custom ASR system is intentionally **not included in this public repository**.

This repository therefore represents the **initial engineering prototype**, while the later model-development work remains private.

---

## Engineering Challenges Explored

The v1 prototype provided an opportunity to investigate several practical problems involved in building a wearable speech-to-text system.

### 1. Real-time communication

Speech recognition introduces network and processing latency. A wearable system needs sufficiently fast transcription to remain useful during conversation.

### 2. Hardware constraints

The system must operate with constrained embedded hardware while maintaining reliable communication with the application.

### 3. Display constraints

A wearable display has limited resolution and viewing area. Text therefore needs to be presented in a readable manner without overwhelming the user.

### 4. Network dependency

The API-based architecture requires network connectivity. This became an important limitation motivating later investigation into a custom/local ASR pipeline.

### 5. Low-resource language support

Nepali speech recognition presents additional challenges compared with high-resource languages because of differences in available datasets, linguistic resources, and model performance.

---

## Project Goals

The broader goals of ShabdaSpecs are:

* Develop accessible Nepali speech-to-text technology
* Explore wearable interfaces for assistive communication
* Investigate low-resource Nepali ASR
* Reduce dependence on external speech recognition services
* Build an end-to-end embedded + AI system
* Explore real-time speech processing on constrained platforms

---

## Current Status

**Repository:** ShabdaSpecs v1 — Initial Prototype

**Status:** Prototype / Research Project

The repository contains the first application and embedded-system implementation used to explore the ShabdaSpecs concept.

The later custom Nepali ASR implementation is maintained separately and is not publicly released in this repository.

---

## Future Work

Potential future directions include:

* Local/offline Nepali ASR inference
* Improved Nepali ASR accuracy
* Reduced transcription latency
* Noise-robust speech recognition
* Improved wearable display design
* Better power efficiency
* Speaker-independent recognition
* Real-world testing with users
* Integration of a custom Nepali ASR model

---

## Project Context

ShabdaSpecs is a final-year engineering project exploring the intersection of:

* Speech and Language AI
* Low-resource language technology
* Embedded systems
* Wearable computing
* Assistive technology

The project evolved from an API-based proof of concept toward research into a custom Nepali automatic speech recognition system.

---

## Disclaimer

This repository represents the **v1 prototype** of ShabdaSpecs.

It is not the final implementation of the project's Nepali ASR system. The custom ASR training pipeline, model development, datasets, and related research code are intentionally not included in this public repository.

# Evolution of ShabdaSpecs

The ShabdaSpecs project has progressed through multiple development stages.

### v1 — API-Based Prototype

The first version focused on validating the complete wearable speech-to-text pipeline.

```text
Speech
  ↓
Sarvam AI API
  ↓
Nepali Transcription
  ↓
Application
  ↓
ESP32 / OLED
```

The v1 system used the **Sarvam AI speech recognition API** rather than a custom-trained ASR model.

The primary goal was to validate:

* Audio capture
* Speech-to-text communication
* Application-to-ESP32 communication
* Caption delivery
* OLED-based text display
* End-to-end system latency

This version established the basic feasibility of the ShabdaSpecs concept.

---

### v2 — Custom Nepali ASR Prototype

The second version moved beyond the external API approach and explored a **custom Nepali automatic speech recognition pipeline**.

The v2 development includes:

```text
Nepali Speech Dataset
        ↓
Audio Preprocessing
        ↓
16 kHz Resampling
        ↓
Text Normalization
        ↓
Vocabulary Preparation
        ↓
Wav2Vec2 / XLSR-53
        ↓
CTC Fine-tuning
        ↓
WER Evaluation
        ↓
Custom Nepali ASR
```

The objective of v2 was to investigate whether a model trained specifically for Nepali could replace the external ASR dependency and provide greater control over the speech recognition system.

The v2 prototype successfully established the **custom ASR training and evaluation pipeline**, but its current recognition quality and real-time performance are **not yet sufficient for reliable deployment in the wearable system**.

Current limitations include:

* Recognition errors on conversational speech
* Performance degradation in noisy environments
* Limited real-time inference efficiency
* Model size and computational constraints
* Latency considerations for wearable deployment
* Need for further dataset and model optimization

Therefore, v2 should currently be considered an **experimental research prototype rather than a production-ready ASR system**.

---

### Development Direction

The project is moving toward improving the custom ASR system rather than relying permanently on a third-party API.

The long-term architecture is:

```text
Microphone
    ↓
Audio Preprocessing
    ↓
Custom Nepali ASR
    ↓
Nepali Text
    ↓
ESP32 / Wearable Display
```

Future work includes improving:

* Nepali ASR accuracy
* WER
* Noise robustness
* Inference latency
* Model efficiency
* Dataset quality and diversity
* Deployment on resource-constrained hardware

The public repository contains the **v1 application prototype**. The v2 custom ASR implementation and associated research code are maintained separately and are not included in this public repository.

