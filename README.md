## Evolution of ShabdaSpecs

The ShabdaSpecs project has progressed through multiple development stages, moving from an API-based proof of concept toward a custom Nepali speech recognition system.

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

This version established the basic feasibility of the ShabdaSpecs concept and helped identify practical challenges associated with network-based speech recognition and wearable interfaces.

---

### v2 — Custom Nepali ASR Prototype

The second version moved beyond the external API approach and explored a **custom Nepali automatic speech recognition pipeline**.

The initial v2 model-development pipeline was based on **Wav2Vec2/XLSR-53**:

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

The objective was to reduce dependence on third-party speech recognition services and gain greater control over the Nepali ASR system.

The v2 work established a complete custom ASR training and evaluation pipeline, including:

* Nepali speech dataset preparation
* Audio preprocessing
* 16 kHz audio resampling
* Text normalization
* Vocabulary preparation
* CTC-based model fine-tuning
* WER-based evaluation
* Error analysis

However, the current Wav2Vec2-based system is still an **experimental prototype**. Its recognition quality and inference efficiency are not yet sufficient for reliable real-time deployment in the wearable system.

Current limitations include:

* Recognition errors on conversational speech
* Performance degradation in noisy environments
* Inference latency
* Model size and computational requirements
* Difficulty integrating the current Wav2Vec2 inference pipeline directly into the Flutter/Dart application
* Need for further optimization and evaluation

---

### Current Development — Evaluating Whisper

Based on the limitations encountered with the Wav2Vec2 deployment path, the project is now gradually evaluating **Whisper-based ASR** as an alternative.

The motivation is primarily **deployment practicality** rather than assuming that one architecture is universally better than another.

The current direction is:

```text
Nepali Speech
      ↓
Audio Preprocessing
      ↓
Whisper-based ASR
      ↓
Nepali Text
      ↓
Flutter / Application
      ↓
ESP32
      ↓
OLED Display
```

Whisper is being investigated because its available implementations and deployment approaches may provide a more practical path toward integrating speech recognition into the application's existing software stack.

The project is therefore moving through an iterative model-development process:

```text
v1
Sarvam AI API
    ↓
System-level prototype

        ↓

v2
Wav2Vec2 / XLSR-53
    ↓
Custom Nepali ASR
    ↓
Training + Evaluation

        ↓

Current Research
Whisper
    ↓
Evaluate accuracy,
latency, resource requirements
and deployment feasibility
```

The Whisper-based implementation is currently under development and evaluation. It is **not yet being presented as a production-ready replacement** for the Wav2Vec2 system.

---

### Development Direction

The long-term goal is to move toward a custom speech recognition pipeline that provides greater control over the ASR system while remaining practical for real-time wearable deployment.

The intended architecture is:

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

Future work includes:

* Improving Nepali ASR accuracy
* Reducing WER
* Improving robustness to background noise
* Reducing inference latency
* Evaluating Whisper and Wav2Vec2 trade-offs
* Reducing model and memory requirements
* Improving dataset quality and diversity
* Optimizing inference for mobile/embedded environments
* Evaluating offline or low-connectivity operation
* Integrating the final ASR system with the wearable hardware

The public repository contains the **v1 application prototype**. The v2 custom ASR implementation, model-development experiments, training pipeline, datasets, and associated research code are maintained separately and are not included in this public repository.


