---
paths:
  - "Danogotchi/Data/Local/**"
  - "DanogotchiTests/**"
---

- 배포된 모델(`Model`, `ModelV2`)은 고치지 않고 새 모델 버전을 추가한다. 새 버전을 배포하면 `.claude/settings.json`의 deny 목록에도 넣는다.
- `Data/Local/*Entity.swift`는 자동 생성되지 않는다. 모델에 속성을 추가하면 이 파일의 클래스 안에도 `@NSManaged`로 직접 추가한다. 확장에 쓰면 린트가 막는다.
- 테스트에서는 `DanogotchiTests/Support/Data/PersistenceTestSupport.swift`의 `testModel`을 쓴다. 모델을 새로 불러오면 다른 테스트가 실패할 수 있다.
