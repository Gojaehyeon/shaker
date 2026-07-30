# 🥚 Shaker

흔들면 진짜 쉐이커처럼 소리 나는 아이폰 에그 쉐이커 앱.

<img src="docs/screenshot.png" width="300" alt="Shaker 스크린샷">

## 특징

- **흔들어서 연주** — CoreMotion 가속도계로 흔드는 방향이 바뀔 때마다 트리거. 진짜 쉐이커처럼 왕복마다 "착착" 울려서 리듬 악기로 쓸 수 있다
- **100% 사운드 합성** — 음원 파일 없이 PhISEM(확률적 그레인 + 공명 필터) 물리 모델링으로 실시간 생성. 마라카스 / 에그 쉐이커 / 방울 3가지
- **세기 반응** — 살살 흔들면 여리게, 세게 흔들면 알갱이가 더 오래 구른다. 햅틱도 세기 연동
- **나무 에그 디자인** — SwiftUI로 그린 우드 텍스처 에그 (이미지 에셋 없음)

## 빌드

```bash
brew install xcodegen
xcodegen generate
open Shaker.xcodeproj
```

iOS 17+, 시뮬레이터에서는 에그를 탭해서 연주.
