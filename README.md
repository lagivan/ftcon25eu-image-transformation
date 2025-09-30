# Image Transformation App 🤖✨

An AI-powered Flutter app that transforms your images with a single click. This project was vibe-coded with assistance from Google's Gemini.

![App Screenshot](app_screenshot.jpg)

## Features

- **AI-Powered Transformations:** Leverage Gemini to apply creative filters and effects to your images.
- **Superhero Mode:** Automatically turn any living being in your photos into a superhero.
- **Randomizer:** Don't know what you want? Let the AI choose a random transformation for you.
- **Flexible Input:** Supports pasting image URLs or uploading directly from your device.
- **Comparison View:** Instantly see the original and transformed images side-by-side.

## Getting Started

Follow these instructions to get a copy of the project up and running on your local machine.

### Prerequisites

- You need to have the [Flutter SDK](https://flutter.dev/docs/get-started/install) installed.
- A configured Firebase project.

### Installation & Setup

1.  **Clone the repository:**

2.  **Set up Firebase:**
    This project uses the `firebase_ai` package, which requires a Firebase project to communicate with the Gemini API.

    - Go to the [Firebase Console](https://console.firebase.google.com/) and create a new project.
    - Follow the instructions to add an Android app and an iOS app to your project.
    - **For Android:** Download the `google-services.json` file and place it in the `android/app/` directory.
    - **For iOS:** Download the `GoogleService-Info.plist` file and place it in the `ios/Runner/` directory.

3.  **Install dependencies:**
    ```sh
    flutter pub get
    ```

4.  **Run the application:**
    ```sh
    flutter run
    ```

---
*This README was generated with help from an AI assistant.*