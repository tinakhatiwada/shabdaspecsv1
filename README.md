## Evolution of ShabdaSpecs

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

