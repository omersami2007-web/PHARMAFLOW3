# Backend To-Do List

This document lists all features in the UI designs that require backend support, their priority, estimated complexity, and current status.

| Feature | Required Backend | Priority | Estimated Complexity | Current Status |
| :--- | :--- | :--- | :--- | :--- |
| **Reset Device Binding (from Representative Detail)** | Supabase API/Trigger to reset device binding | High | Medium | Fully Integrated (reused existing reset logic) |
| **Voice Search and Mic Recording** | Transcription/NLP engine integration | Low | High | Partially Integrated (uses local SpeechRecognizer) |
| **Synchronization Center Detailed Stats** | Extended sync metrics table | Medium | Medium | Integrated (using local sync trigger stats) |
| **Audit Logs Search & Filtering** | Backend-side filtering for audit table | Medium | Low | Integrated (local filter over sync data) |
