# 심사 메모 · 개인정보처리방침 추가 문안 — 베트남어유니버스 (2026-11-02, 한자 앱 문안을 옮김)

> 구성: Talkverse ID 로그인(선택) + 인앱 구입 6개(2026-11-09 가격 확정, ~/talkverse/PRICING.md — 언어 1개월·3개월·1년 자동 갱신 구독, 언어 평생, 종합 1년·평생). 4.3 대비 문단·스토어 설명은 listing.md. 한자 앱(hanja-app `docs/store/`)과 같은 서버·같은 흐름.
> **아직 정하지 않은 것**: 무료/유료 범위(지금 앱은 아무것도 잠그지 않음), 개인정보처리방침 https://talkverse.uk/talkverse/vi/privacy/ (2026-11-09 확인).
> ⚠ 스토어판에는 GitHub 자체 업데이트(「앱 업데이트」 타일, `REQUEST_INSTALL_PACKAGES`)를 빼야 한다 — Play 정책 위반. iOS 는 원래 설치가 안 되므로 타일만 숨기면 됨.

## App Store Connect "심사 정보 → 메모"

```
[로그인] 로그인은 선택입니다. 모든 학습 기능은 로그인 없이 사용할 수 있고, 로그인은 구매 복원과 기기 간 이용권 공유에만 쓰입니다.
- 로그인 화면: 나 탭 → 맨 위 「로그인」. Apple로 로그인 + 이메일 로그인(심사·테스트용).
- 데모 계정(이메일 로그인): review@talkverse.uk / 비밀번호: <Doppler keys/prd TALKVERSE_REVIEW_ACCOUNT 에서 복사> — 이 계정에는 평생 이용권(lang vi)이 들어 있습니다.
- 계정 삭제: 나 탭 → 계정 삭제(확인 창) → 서버에서 개인정보가 삭제되고 모든 기기에서 로그아웃됩니다.
[인앱 구입] 자동 갱신 구독 lang_vi_1m·lang_vi_3m·lang_vi_1y·all_1y, 비소모성 lang_vi_life·all_life(평생 = 서비스 운영 기간 동안). 나 탭 → 「이용권」 → 상품 선택 → [구매], [이전 구매 복원]. 결제 화면에 가격·기간·자동 갱신·해지 방법·약관·개인정보처리방침이 있습니다. Sandbox 계정으로 시험할 수 있고 로그인 없이도 구매·복원이 됩니다.

[Sign-in] Optional. Every learning feature works without an account; sign-in is only for restoring purchases across devices.
- Where: Me tab → "로그인" at the top (Sign in with Apple, or email sign-in for review/testing).
- Demo account (email sign-in): review@talkverse.uk / password: <paste from Doppler> — it already owns the Lifetime Pass.
- Account deletion: Me tab → "계정 삭제" (confirmation) → personal data is deleted server-side and all sessions are revoked.
[IAP] Auto-renewable subscriptions lang_vi_1m, lang_vi_3m, lang_vi_1y, all_1y and non-consumables lang_vi_life, all_life (lifetime = for as long as the service operates). Me tab → "이용권" → pick a plan → buy / restore. The sheet shows price, period, auto-renewal, how to cancel, Terms and Privacy Policy. Works with a Sandbox account; sign-in is not required.
[Not a re-skin] See the family paragraph in docs/store/listing.md (paste it here).
```

## 개인정보처리방침에 넣을 절(talkverse.uk 세션 반영 요청)
한자 앱 방침 §8 「계정(선택)·결제」와 같은 문안에서 앱 이름만 「베트남어유니버스」로. 계정 삭제 안내 https://talkverse.uk/account/delete

## 사용자가 할 일
- 개발자 포털: App ID `com.talkverse.vietnameseUniverse` 에 **Sign in with Apple** capability 켜기(Services ID `com.talkverse.auth` 에 "Group with existing primary").
- App Store Connect: 인앱 구입 비소모성 `com.talkverse.vietnameseUniverse.lifetime` 등록(심사 스크린샷 = 평생 이용권 시트).
- Play Console: 일회성 상품 `lang_vi`.
- talkverse.uk 세션: 데모 계정에 lang `vi` 이용권 부여, 플랜 `lang_vi_life`.
