# Unique MSP AgroConnect

Android Flutter starter project for Unique MSP Cooperative Society – Wamba.

**Motto:** Smart Farming, Better Harvest  
**Public support number:** 08089104414

## Current prototype features
- Home screen with cooperative identity and service shortcuts
- Farmer question/request form
- Local request list on the same device
- Tap-to-call support number
- Learning centre placeholders

## Important limitations
This is a buildable starter prototype, not a finished production service. Requests currently remain on the device where they are entered. To make every cooperative member receive requests and notifications, and to support member replies, farmer IDs, video uploads/delivery and shared call handling, the cooperative must configure a secure backend (for example Firebase), access rules, push-notification service and video storage. The public phone number currently opens the phone dialler; it does not distribute incoming calls among members.

## Build
The included `codemagic.yaml` asks Codemagic to generate the Android platform scaffolding, fetch Flutter packages and build a release APK.
