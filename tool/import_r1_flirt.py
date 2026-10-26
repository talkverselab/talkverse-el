# -*- coding: utf-8 -*-
"""R1 플러팅 100문장(데이팅·클럽 첫만남, 남→여 anh→em 고정)을 stage 5~8로 추가.

- stage 5: 인사·접근 / 6: 칭찬 / 7: 대화 질문 / 8: 데이트 제안
- 호칭 변형(variants) 없음 — anh→em 고정 상황이라 코어5 변형이 부자연.
- freq=0 (코퍼스 빈도 아님), len=음절 수.
- 멱등: 같은 vi 가 이미 있으면 건너뜀. 원본 100번 중 91번은 54번과 동일 문장이라 제외(99문장).
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
P = ROOT / 'assets/data/sentences/vi_r1_sentences.json'

# (stage, vi, ko)
ROWS = [
    # ── stage 5: 인사·접근 (1~30)
    (5, "Xin chào, anh tên là Minsu. Em tên gì?", "안녕, 나는 민수야. 이름이 뭐야?"),
    (5, "Em đẹp quá tối nay.", "오늘 정말 예쁘네."),
    (5, "Anh ngồi đây được không?", "여기 앉아도 돼?"),
    (5, "Em hay đến đây không?", "자주 와?"),
    (5, "Rất vui được gặp em.", "만나서 반가워."),
    (5, "Chào cô gái xinh đẹp!", "안녕, 미녀!"),
    (5, "Anh mời em uống gì không?", "뭐 마실래? 내가 살게."),
    (5, "Em cười đẹp quá.", "미소가 정말 예뻐."),
    (5, "Này em, khỏe không?", "뭐 해? 괜찮아?"),
    (5, "Em nhảy giỏi quá!", "춤 진짜 잘 춰!"),
    (5, "Em từ đâu đến?", "어디서 왔어?"),
    (5, "Anh là du khách Hàn Quốc.", "나는 한국 관광객이야."),
    (5, "Chúng ta nói chuyện chút nhé?", "우리 조금 이야기할까?"),
    (5, "Em mặc đẹp quá hôm nay.", "오늘 옷차림 진짜 예뻐."),
    (5, "Anh thấy em ở đây lần đầu.", "여기서 너 처음 보는 것 같아."),
    (5, "Chào em!", "안녕!"),
    (5, "Em cười làm anh vui.", "네 미소가 나를 기쁘게 해."),
    (5, "Anh ngồi cùng em được không?", "같이 앉아도 될까?"),
    (5, "Tối nay vui không em?", "오늘 밤 즐거워?"),
    (5, "Em thích chỗ này à?", "여기 좋아해?"),
    (5, "Anh mời em ly nước nhé.", "내가 음료 한 잔 살게."),
    (5, "Em xinh nhất ở đây.", "여기서 제일 예뻐."),
    (5, "Chuyện gì vậy em?", "무슨 일 있어?"),
    (5, "Anh muốn làm quen với em.", "너랑 친해지고 싶어."),
    (5, "Em đang nghe nhạc gì?", "무슨 음악 듣고 있어?"),
    (5, "Nhảy cùng anh không?", "나랑 춤출까?"),
    (5, "Em có bạn trai chưa?", "남자친구 있어?"),
    (5, "Anh tên Minsu, em tên gì?", "나는 민수, 너는?"),
    (5, "Đêm nay đông vui quá!", "오늘 밤 사람 많고 재밌다!"),
    (5, "Anh thích nói chuyện với em.", "너랑 이야기하는 거 좋아."),
    # ── stage 6: 칭찬 (31~60)
    (6, "Đôi mắt em đẹp lắm.", "눈이 정말 아름다워."),
    (6, "Anh thích style của em.", "스타일 좋아."),
    (6, "Em thơm quá.", "향기 좋아."),
    (6, "Tóc em đẹp lắm.", "머리 예뻐."),
    (6, "Em dễ thương quá!", "진짜 귀여워!"),
    (6, "Em mặc váy đẹp quá.", "그 드레스 잘 어울려."),
    (6, "Nụ cười em dễ thương.", "미소가 귀여워."),
    (6, "Da em trắng lắm.", "피부 하얗고 좋아."),
    (6, "Em trẻ trung quá.", "정말 젊고 활기차."),
    (6, "Anh mê cách em cười.", "네 웃는 방식에 반했어."),
    (6, "Em có gu thời trang hay.", "패션 센스 좋다."),
    (6, "Giọng em dễ nghe.", "목소리 듣기 좋아."),
    (6, "Em là người vui tính.", "너 재미있는 사람 같아."),
    (6, "Anh thích đôi mắt em.", "네 눈이 마음에 들어."),
    (6, "Em đẹp tự nhiên.", "자연스럽게 예뻐."),
    (6, "Nụ hôn của em chắc ngọt lắm.", "네 입술은 달콤할 것 같아."),
    (6, "Em làm anh muốn biết thêm.", "너 때문에 더 알고 싶어져."),
    (6, "Body em đẹp.", "몸매 좋아."),
    (6, "Em sexy quá.", "섹시하다."),
    (6, "Anh không thể rời mắt khỏi em.", "너한테서 눈을 뗄 수가 없어."),
    (6, "Em là hoa khôi ở đây.", "여기서 제일가는 미인이야."),
    (6, "Cười lên em, anh thích.", "웃어봐, 좋아."),
    (6, "Em có năng lượng tích cực.", "긍정 에너지 느껴져."),
    (6, "Anh mê em rồi.", "너한테 반했어."),
    (6, "Em là kiểu người anh thích.", "내가 좋아하는 타입이야."),
    (6, "Da em mịn quá.", "피부 부드러워."),
    (6, "Em đáng yêu từ cái nhìn đầu.", "첫눈에 사랑스러워."),
    (6, "Anh thích tóc em.", "머리카락 좋아."),
    (6, "Em làm đêm nay đặc biệt.", "너 때문에 오늘 밤 특별해."),
    (6, "Em tuyệt vời.", "최고야."),
    # ── stage 7: 대화 질문 (61~80)
    (7, "Em thích làm gì khi rảnh rỗi?", "시간 날 때 뭐 해?"),
    (7, "Nhạc ở đây hay quá phải không?", "여기 음악 좋지?"),
    (7, "Em đi với bạn à?", "친구랑 왔어?"),
    (7, "Em thích quán cà phê nào ở Sài Gòn?", "사이공에서 좋아하는 카페 있어?"),
    (7, "Kể anh nghe về em đi.", "너에 대해 이야기해줄래?"),
    (7, "Em đang học hay đi làm?", "공부해? 아니면 일해?"),
    (7, "Cuối tuần em hay làm gì?", "주말에 뭐 해?"),
    (7, "Em thích ăn món gì?", "뭐 먹는 거 좋아해?"),
    (7, "Anh là người Hàn Quốc.", "나는 한국 사람이야."),
    (7, "Em có hay đi club không?", "클럽 자주 가?"),
    (7, "Hôm nay em vui không?", "오늘 기분 좋아?"),
    (7, "Anh muốn biết em hơn.", "너를 더 알고 싶어."),
    (7, "Em ở quận nào?", "어느 구에 살아?"),
    (7, "Chúng ta chụp ảnh chung nhé?", "같이 사진 찍을까?"),
    (7, "Em thích uống gì?", "뭐 마실래?"),
    (7, "Anh mời em nhé.", "내가 살게."),
    (7, "Em cười nhiều đi.", "많이 웃어봐."),
    (7, "Anh thấy em rất đặc biệt.", "너 정말 특별해 보여."),
    (7, "Nói anh nghe em thích gì?", "네가 좋아하는 거 말해줄래?"),
    (7, "Chúng ta làm quen được không?", "우리 친해질까?"),
    # ── stage 8: 데이트 제안 (81~100, 91번은 54번과 중복이라 제외)
    (8, "Mai em rảnh không?", "내일 시간 돼?"),
    (8, "Mình đi cà phê nhé?", "커피 한 잔 할까?"),
    (8, "Anh thích ở bên em.", "너랑 같이 있고 싶어."),
    (8, "Em làm anh vui lắm.", "너 때문에 기분 좋아."),
    (8, "Cho anh số điện thoại em được không?", "번호 알려줄래?"),
    (8, "Mình gặp lại lần sau nhé?", "다음에 또 만나자."),
    (8, "Em nhảy cùng anh đi.", "나랑 춤춰."),
    (8, "Anh không muốn rời em.", "너랑 헤어지기 싫어."),
    (8, "Em là người anh đang tìm.", "네가 내가 찾던 사람이야."),
    (8, "Đi dạo một chút không?", "산책할까?"),
    (8, "Em sexy quá đêm nay.", "오늘 밤 정말 섹시해."),
    (8, "Cảm ơn em đã trò chuyện.", "이야기해줘서 고마워."),
    (8, "Mình add Facebook nhé?", "페이스북 친구 추가할까?"),
    (8, "Em làm anh muốn hẹn hò.", "너랑 데이트하고 싶어져."),
    (8, "Tối mai mình đi ăn nhé?", "내일 저녁 같이 먹을까?"),
    (8, "Em là cô gái tuyệt nhất tối nay.", "오늘 밤 최고의 여자야."),
    (8, "Anh nhớ em rồi.", "벌써 너 생각나."),
    (8, "Hẹn em lần sau.", "다음에 보자."),
    (8, "Chúc em buổi tối vui vẻ!", "좋은 밤 보내!"),
]


def main():
    data = json.loads(P.read_text(encoding='utf-8'))
    have = {s['vi'] for s in data['sentences']}
    dup_in_rows = len(ROWS) - len({vi for _, vi, _ in ROWS})
    if dup_in_rows:
        raise SystemExit(f'ROWS 내부 중복 {dup_in_rows}건 — 데이터 확인 필요')

    added = 0
    for stage, vi, ko in ROWS:
        if vi in have:
            continue
        data['sentences'].append({
            'vi': vi,
            'ko': ko,
            'freq': 0,
            'len': len(vi.split()),
            'stage': stage,
            'addr': {'self': 'anh', 'other': 'em'},
        })
        have.add(vi)
        added += 1

    data['_note'] += (' | 5~8단계=플러팅(데이팅·클럽 첫만남) 99문장, anh→em 고정이라'
                      ' 호칭 variants 없음, freq=0.')
    P.write_text(json.dumps(data, ensure_ascii=False, indent=1) + '\n',
                 encoding='utf-8')
    print(f'added={added} total={len(data["sentences"])}')


if __name__ == '__main__':
    main()
