# 📦 Mobile Streaming Rules (RTMP)

The four encoder settings the Flutter streaming plugin must use. They work as a
matched set — change one and the others have to follow.

| Setting | Target value | Why it's the rule for mobile |
|---|---|---|
| **Resolution** | 720p (1280 × 720) | 1080p is a trap on mobile — it makes the phone's chip process more than double the pixels, causing overheating and lag. 720p still looks crisp on dashboard tablets and monitoring screens. |
| **Framerate** | 30 fps | Never use 60 fps for surveillance/utility apps. 30 fps gives smooth, fluid vehicle video without wasting bandwidth and processing cycles. |
| **Video bitrate** | 2000 kbps (2 Mbps) | The "speed" of the network pipe. 2 Mbps is the sweet spot for 720p@30: low enough to survive a drop to 3 bars of LTE, high enough that road signs don't turn into blocky mush. |
| **Keyframe interval** | 2.0 s (≈ 60 frames) | Crucial for RTMP. Encoders only send the *changes* between frames; a keyframe (IDR/I-frame) is a complete image. Forcing a full image every 2 s lets the server recover instantly when packets drop. |
