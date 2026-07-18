# SyncedIn 📚✨

### A Gamified Learning App for High School Students Fostering Focused Self-Learning and Collaborative Engagement

> Undergraduate Thesis — Bachelor of Science in Information Technology  
> College of Information and Communications Technology  
> West Visayas State University, Iloilo City, Philippines (2026)

**Authors:** Kent Jasper A. Abella · Louise Kylle G. Bulan · Rhazel May B. Despi · Rhesty John J. Fernandez · Jemmart O. Gumban  
**Adviser:** Mr. John Cristopher A. Mateo

---

## Overview

SyncedIn is a gamified mobile application designed to address fragmented study tools and digital distraction among high school students. Rather than forcing students to juggle multiple apps — AI summarizers, focus timers, and quiz platforms — SyncedIn unifies all of these into a single, cohesive learning hub.

The app combines four core pillars:

- **Generative AI** (Google Gemini API) for automated review materials and quiz generation
- **Gamification** (XP, streaks, badges, leaderboards, avatar customization) for motivation
- **Focus Mode** to actively limit digital distractions during study sessions
- **Collaborative Study Rooms** for peer-based learning

---

## Problem Statement

Philippine students spend an average of nearly 9 hours online daily, with distractions, low motivation, and fragmented study tools being key barriers to effective learning. Existing platforms like NotebookLM, Quizlet, Forest, and Kahoot! each solve one problem in isolation — forcing constant app-switching that breaks focus and increases cognitive load.

SyncedIn was built to resolve this by centralizing all essential study features into one platform.

---

## Features

### 🤖 AI-Powered Study Materials

- Upload PDF, DOCX, or PPT files as source texts
- Gemini API automatically generates summarized review materials
- Automated quiz generation from uploaded content
- AI content validated using ROUGE metrics and Google Cloud KPIs

### 🎮 Gamification System

- **Streaks** — daily login and study consistency rewards
- **XP & Leveling** — experience points earned from completing activities
- **Achievement Badges** — unlocked by reaching milestones
- **Leaderboards** — class-wide rankings to encourage healthy competition
- **Avatar Customization** — in-game shop for purchasing avatar items with earned currency

### 🧘 Focus Mode

- Temporarily blocks distracting apps and notifications via Android's Do Not Disturb (DND) API
- Uses Android platform channels (MethodChannels) for native system integration
- Rewards students for completing focus sessions

### 🤝 Collaborative Study Rooms

- Create or join study rooms with classmates
- Room Moderator role (typically a class representative) manages the room
- Shared note contributions and study materials within rooms
- Class-wide leaderboard visible inside rooms

### 👤 Personal Study Space

- Individual dashboard for managing uploaded documents and generated materials
- Track personal streaks, XP, and badge progress

---

## Tech Stack

| Layer                | Technology                                          |
| -------------------- | --------------------------------------------------- |
| **Frontend**         | Flutter (Dart ^3.4.1), Flutter SDK ^3.22.2          |
| **State Management** | Provider ^6.0.5                                     |
| **Backend**          | Firebase (Authentication, Cloud Firestore, Storage) |
| **AI**               | Google Gemini API (Gemini Pro)                      |
| **Game Engine**      | Flutter Flame ^1.30.1 (avatar/sprite rendering)     |
| **File Processing**  | Cloud Convert API                                   |
| **Version Control**  | Git & GitHub                                        |
| **Design**           | Figma (wireframes & prototypes)                     |
| **IDE**              | Visual Studio Code + Android Studio (SDK/AVD)       |

---

## Architecture

SyncedIn follows a layered software architecture:

- **Application Layer** — Flutter-based UI (Android-first)
- **Service Layer** — AI Services (Gemini API), Gamification Engine, Focus Mode logic via MethodChannels
- **Data Layer** — Firebase Firestore (user profiles, quiz results, streaks, study room data)

The system was modeled using the **Input-Process-Output (IPO)** framework:

- **Input:** Flutter/Gemini tools, user-uploaded study materials, ISO/IEC 25010 quality standards
- **Process:** Agile development cycles, AI content generation, gamification and focus logic
- **Output:** The SyncedIn mobile application

---

## Development Methodology

The system was developed using the **Agile methodology**, enabling iterative development, continuous user feedback, and incremental feature releases throughout the project lifecycle.

---

## System Requirements

### For Developers / Testers

| Component | Minimum                               | Recommended                             |
| --------- | ------------------------------------- | --------------------------------------- |
| Processor | Intel Core i5 (8th Gen) / AMD Ryzen 5 | Intel Core i7 (12th Gen) / AMD Ryzen 7+ |
| OS        | Windows                               | Windows 10/11                           |
| RAM       | 8 GB                                  | 16 GB                                   |
| Storage   | 256 GB SSD                            | 512 GB SSD                              |
| Internet  | 10 Mbps                               | 50 Mbps+                                |

### For Users (Students)

| Component | Minimum            | Recommended    |
| --------- | ------------------ | -------------- |
| Device    | Android Smartphone | Android 12+    |
| RAM       | 3 GB               | 4 GB+          |
| Storage   | 200 MB free        | 1 GB free      |
| Processor | Quad-core          | Octa-core+     |
| Internet  | Stable 3G          | 4G LTE / Wi-Fi |

---

## Evaluation & Results

The system was evaluated under **ISO/IEC 25010** quality standards across three evaluator groups:

| Evaluator Group                 | n   | Mean Score | Rating         |
| ------------------------------- | --- | ---------- | -------------- |
| Students                        | 20  | 4.47       | Strongly Agree |
| IT Experts                      | 5   | 4.66       | Strongly Agree |
| Licensed Teachers (usability)   | 5   | 4.71       | Strongly Agree |
| Licensed Teachers (AI accuracy) | 16  | 4.50       | Outstanding    |

AI-generated content quality was measured using **ROUGE-1, ROUGE-2, and ROUGE-L** F1 scores across multiple subjects, confirming the accuracy and suitability of AI outputs for direct student use.

---

## Limitations

- Operates on Firebase Spark (free-tier), which limits data throughput and scalability
- Gemini API usage is subject to quota limits (requests per minute/day, token limits)
- Focus Mode is implemented for **Android only**
- Does not include teacher-led instruction, grading, or formal academic tracking
- Study evaluates short-term engagement and usability — long-term academic impact is out of scope

---

## Key Dependencies

```yaml
dependencies:
  flutter_sdk: ^3.22.2
  dart: ^3.4.1
  provider: ^6.0.5
  firebase_auth: (latest)
  cloud_firestore: (latest)
  firebase_storage: (latest)
  # Google Gemini API (via REST or Dart SDK)
```

---

## Keywords

`Gamification` · `Generative AI` · `Digital Distraction` · `Focus Mode` · `Collaborative Learning` · `ISO/IEC 25010` · `Flutter` · `Firebase` · `Gemini API`

---

## License

This project is an undergraduate thesis developed for academic purposes at West Visayas State University. Please contact the authors for inquiries regarding use or replication of this work.
