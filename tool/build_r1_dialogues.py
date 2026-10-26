# -*- coding: utf-8 -*-
"""R1 기초회화 = 상황 중심 8줄 다이얼로그 10개(80줄) 생성.

옛 R1 100문장 통암기를 대체. 종결사 15 + 기능어 9그룹을 10개 상황 전반에 분산,
각 항목이 최소 2~3회 반복되게 설계. 남부(사이공) 구어, 초보용(R2 데이팅보다 쉬움).

화자: A = 학습자(anh, 남성 보이스) / B = 상대(em·chị 등, 여성 보이스).
각 줄: vi(베트남어) · ko(한국어 뜻) · read(한글 독음). 스키마는 R2 호환 + targets.
⚠️ 다이얼로그·독음 모두 원어민 감수 전제(미세한 어색함 가능). 독음=남부 근사.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'assets/data/dialogues/vi_r1_dialogues.json'


def L(sp, vi, ko, read):
    return {'sp': sp, 'vi': vi, 'ko': ko, 'read': read}


DIALOGUES = [
    {
        'id': 1, 'topic': '첫 만남', 'title': '첫인사·자기소개',
        'targets': ['vậy', 'hả', 'à', 'thôi', 'nha', 'chứ',
                    'là', 'mới', 'quá', 'rồi', 'cho', 'được'],
        'lines': [
            L('A', 'Chào em, anh tên Minsu. Em tên gì vậy?', '안녕, 난 민수야. 이름이 뭐야?', '짜오 엠, 안 텐 민수. 엠 텐 지 버이?'),
            L('B', 'Dạ em tên Linh. Anh là người Hàn hả?', '전 린이에요. 한국 사람이세요?', '자 엠 텐 린. 안 라 응어이 한 하?'),
            L('A', 'Ừ, anh là người Hàn. Anh mới qua Việt Nam à.', '응, 한국 사람이야. 베트남 막 왔어.', '으, 안 라 응어이 한. 안 머이 꽈 비엣 남 아.'),
            L('B', 'Vậy hả! Anh nói tiếng Việt giỏi quá.', '그렇구나! 베트남어 진짜 잘하네요.', '버이 하! 안 노이 띠엥 비엣 조이 꽈.'),
            L('A', 'Đâu có, anh học chút chút thôi à.', '아니야, 조금 배웠을 뿐이야.', '더우 꼬, 안 헙 쭛 쭛 토이 아.'),
            L('B', 'Anh ở Việt Nam bao lâu rồi?', '베트남 온 지 얼마나 됐어요?', '안 어 비엣 남 바오 러우 조이?'),
            L('A', 'Mới một tuần à. Em chỉ tiếng Việt cho anh nha.', '일주일밖에 안 됐어. 베트남어 좀 가르쳐줘.', '머이 못 뚜언 아. 엠 찌 띠엥 비엣 쩌 안 냐.'),
            L('B', 'Dạ được chứ! Mình làm bạn nha anh.', '좋죠! 우리 친구 해요.', '자 득 쯔! 민 람 반 냐 안.'),
        ],
    },
    {
        'id': 2, 'topic': '카페·식당', 'title': '주문하고 계산하기',
        'targets': ['ơi', 'nha', 'ạ', 'vậy', 'đó', 'nè',
                    'cho', 'một', 'ở', 'hay', 'bao nhiêu', 'của'],
        'lines': [
            L('A', 'Em ơi, cho anh một ly cà phê sữa đá nha.', '저기요, 연유 아이스커피 한 잔 주세요.', '엠 어이, 쩌 안 못 리 까 페 스어 다 냐.'),
            L('B', 'Dạ, anh uống ở đây hay mang đi ạ?', '네, 여기서 드세요 아니면 포장이세요?', '자, 안 우옹 어 더이 하이 망 디 아?'),
            L('A', 'Anh ngồi đây. Bao nhiêu tiền vậy em?', '여기서요. 얼마예요?', '안 응오이 더이. 바오 니에우 띠엔 버이 엠?'),
            L('B', 'Dạ ba lăm ngàn ạ. Anh chờ chút xíu nha.', '3만5천이요. 잠깐만 기다리세요.', '자 바 람 응안 아. 안 쩌 쭛 시우 냐.'),
            L('A', 'Ừ. Có wifi không em?', '응. 와이파이 있어요?', '으. 꼬 와이파이 콩 엠?'),
            L('B', 'Dạ có, mật khẩu ghi trên bàn đó anh.', '네 있어요, 비번 테이블에 적혀 있어요.', '자 꼬, 멋 커우 기 쩬 반 도 안.'),
            L('A', 'Tính tiền luôn cho anh nha.', '계산도 같이 해주세요.', '띤 띠엔 루온 쩌 안 냐.'),
            L('B', 'Dạ, cà phê của anh nè, cảm ơn anh ạ!', '네, 커피 나왔어요, 감사합니다!', '자, 까 페 꾸어 안 네, 깜 언 안 아!'),
        ],
    },
    {
        'id': 3, 'topic': '길·이동', 'title': '길 묻고 그랩 타기',
        'targets': ['ơi', 'vậy', 'nha', 'hả', 'đi', 'nghen',
                    'ở đâu', 'gần', 'tới', 'rồi', 'nhưng', 'mà'],
        'lines': [
            L('A', 'Chị ơi, chợ Bến Thành ở đâu vậy?', '저기요, 벤탄시장이 어디예요?', '찌 어이, 쩌 벤 타인 어 더우 버이?'),
            L('B', 'À, gần đây thôi. Em đi thẳng rồi quẹo trái nha.', '아, 가까워요. 쭉 가다가 왼쪽으로 도세요.', '아, 건 더이 토이. 엠 디 탕 조이 꿰오 짜이 냐.'),
            L('A', 'Đi bộ tới đó xa không chị?', '거기까지 걸어가면 멀어요?', '디 보 떠이 도 사 콩 찌?'),
            L('B', 'Không xa đâu, chừng năm phút à.', '안 멀어요, 5분쯤이에요.', '콩 사 더우, 쯩 남 풋 아.'),
            L('A', 'Hay là em đặt Grab cho lẹ hả?', '아니면 그랩 부르는 게 빠를까요?', '하이 라 엠 닷 그랩 쩌 레 하?'),
            L('B', 'Cũng được, nhưng gần mà, đi bộ đi em.', '그래도 되지만, 가까우니까 걸어가요.', '꿍 득, 닁 건 마, 디 보 디 엠.'),
            L('A', 'Dạ, cảm ơn chị nhiều nha.', '네, 정말 감사해요.', '자, 깜 언 찌 니에우 냐.'),
            L('B', 'Ừ, đi cẩn thận nghen!', '응, 조심히 가요!', '으, 디 껀 턴 응엔!'),
        ],
    },
    {
        'id': 4, 'topic': '쇼핑', 'title': '시장에서 흥정하기',
        'targets': ['vậy', 'lắm', 'nha', 'ơi', 'đi', 'đó', 'quá',
                    'cái', 'này', 'hai', 'bao nhiêu', 'được không'],
        'lines': [
            L('A', 'Cái áo này bao nhiêu vậy chị?', '이 옷 얼마예요?', '까이 아오 나이 바오 니에우 버이 찌?'),
            L('B', 'Hai trăm ngàn em, đẹp lắm nha.', '20만이에요, 진짜 예뻐요.', '하이 짬 응안 엠, 데쁘 람 냐.'),
            L('A', 'Mắc quá chị ơi, bớt chút đi.', '너무 비싸요, 좀 깎아주세요.', '막 꽈 찌 어이, 벗 쭛 디.'),
            L('B', 'Ừm… một trăm tám, lấy đi em.', '음… 18만, 가져가요.', '음… 못 짬 땀, 러이 디 엠.'),
            L('A', 'Một trăm rưỡi được không chị?', '15만 안 될까요?', '못 짬 즈어이 득 콩 찌?'),
            L('B', 'Thôi được, bán mở hàng cho em đó.', '그래요, 마수걸이로 주는 거예요.', '토이 득, 반 머 항 쩌 엠 도.'),
            L('A', 'Dạ cảm ơn chị, chị dễ thương quá.', '감사해요, 너무 친절하세요.', '자 깜 언 찌, 찌 제 트엉 꽈.'),
            L('B', 'Ừ, lần sau ghé nữa nha cưng!', '응, 다음에 또 와요!', '으, 런 사우 게 느어 냐 끙!'),
        ],
    },
    {
        'id': 5, 'topic': '약속', 'title': '약속 잡기',
        'targets': ['vậy', 'à', 'nha', 'đó', 'không',
                    'ở', 'còn', 'rồi', 'được không', 'mấy', 'đâu'],
        'lines': [
            L('A', 'Em ở quận mấy vậy?', '몇 군에 살아?', '엠 어 꾸언 머이 버이?'),
            L('B', 'Dạ em ở quận 3. Còn anh?', '전 3군이요. 오빠는요?', '자 엠 어 꾸언 바. 꼰 안?'),
            L('A', 'Anh ở Bình Thạnh. Cuối tuần em rảnh không?', '난 빈탄이야. 주말에 시간 돼?', '안 어 빈 타인. 꾸오이 뚜언 엠 라인 콩?'),
            L('B', 'Dạ em rảnh. Anh tính đi đâu vậy?', '네 한가해요. 어디 가려고요?', '자 엠 라인. 안 띤 디 더우 버이?'),
            L('A', 'Mình đi ăn lẩu rồi đi cà phê nha?', '훠궈 먹고 카페 갈까?', '민 디 안 러우 조이 디 까 페 냐?'),
            L('B', 'Nghe hay đó! Mấy giờ vậy anh?', '좋네요! 몇 시에요?', '응에 하이 도! 머이 저 버이 안?'),
            L('A', 'Sáu giờ chiều được không em?', '저녁 6시 괜찮아?', '사우 저 찌에우 득 콩 엠?'),
            L('B', 'Dạ được, hẹn anh cuối tuần nha!', '네 좋아요, 주말에 봐요!', '자 득, 헨 안 꾸오이 뚜언 냐!'),
        ],
    },
    {
        'id': 6, 'topic': '안부', 'title': '오랜만에 안부 묻기',
        'targets': ['ơi', 'hả', 'vậy', 'mà', 'nha', 'quá',
                    'vẫn', 'đang', 'rồi', 'chưa', 'gần', 'khỏe'],
        'lines': [
            L('A', 'Linh ơi, lâu quá không gặp!', '린, 오랜만이야!', '린 어이, 러우 꽈 콩 갑!'),
            L('B', 'Anh Minsu hả! Dạo này anh khỏe không?', '민수 오빠! 요즘 잘 지내요?', '안 민수 하! 자오 나이 안 쾌 콩?'),
            L('A', 'Anh khỏe. Em vẫn đi làm chỗ cũ hả?', '잘 지내. 너 아직 그 회사 다녀?', '안 쾌. 엠 번 디 람 쪼 꾸 하?'),
            L('B', 'Dạ em đổi việc rồi, đang làm gần nhà.', '저 이직했어요, 지금 집 근처에서 일해요.', '자 엠 도이 비엑 조이, 당 람 건 냐.'),
            L('A', 'Vậy tốt quá. Lúc nào rảnh cà phê nha.', '잘됐네. 언제 시간 되면 커피하자.', '버이 똣 꽈. 룩 나오 라인 까 페 냐.'),
            L('B', 'Ừa, mà anh hết bận chưa vậy?', '네, 근데 오빠 이제 안 바빠요?', '으아, 마 안 헷 번 쯔어 버이?'),
            L('A', 'Hết rồi, giờ rảnh lắm.', '응 다 끝났어, 지금 한가해.', '헷 조이, 저 라인 람.'),
            L('B', 'Vậy mai gặp đi, em nhớ anh quá nha!', '그럼 내일 봐요, 보고 싶었어요!', '버이 마이 갑 디, 엠 녀 안 꽈 냐!'),
        ],
    },
    {
        'id': 7, 'topic': '부탁', 'title': '부탁·도움 요청',
        'targets': ['ơi', 'nha', 'à', 'nè', 'mà',
                    'giúp', 'được không', 'cần', 'với', 'cho', 'đó'],
        'lines': [
            L('A', 'Em ơi, giúp anh chút được không?', '저기, 좀 도와줄 수 있어?', '엠 어이, 줍 안 쭛 득 콩?'),
            L('B', 'Dạ được, anh cần gì ạ?', '네 그럼요, 뭐가 필요하세요?', '자 득, 안 껀 지 아?'),
            L('A', 'Chụp giùm anh tấm hình với, được hông?', '사진 한 장만 찍어줄래?', '쭙 줌 안 떰 힌 버이, 득 홍?'),
            L('B', 'Dạ để em chụp cho. Anh cười lên nha.', '제가 찍어드릴게요. 웃으세요.', '자 데 엠 쭙 쩌. 안 끄어이 렌 냐.'),
            L('A', 'Cảm ơn em nhiều. Đẹp không em?', '고마워. 잘 나왔어?', '깜 언 엠 니에우. 데쁘 콩 엠?'),
            L('B', 'Đẹp đó anh! Anh xem nè.', '잘 나왔어요! 보세요.', '데쁘 도 안! 안 셈 네.'),
            L('A', 'Ừ, em tốt bụng quá à.', '응, 너 정말 착하다.', '으, 엠 똣 붕 꽈 아.'),
            L('B', 'Dạ có gì đâu, chuyện nhỏ mà anh.', '별거 아니에요, 작은 일인걸요.', '자 꼬 지 더우, 쭈옌 뇨 마 안.'),
        ],
    },
    {
        'id': 8, 'topic': '사과·거절', 'title': '약속 거절하고 사과하기',
        'targets': ['ơi', 'nha', 'hả', 'à', 'thôi', 'mà', 'nghen',
                    'không', 'đừng', 'vì', 'phải', 'rồi'],
        'lines': [
            L('A', 'Em ơi, tối nay đi ăn không?', '저기, 오늘 저녁 같이 먹을래?', '엠 어이, 또이 나이 디 안 콩?'),
            L('B', 'Dạ tối nay em bận rồi, xin lỗi anh nha.', '오늘 저녁은 바빠요, 미안해요.', '자 또이 나이 엠 번 조이, 씬 로이 안 냐.'),
            L('A', 'Ủa, có chuyện gì hả em?', '어, 무슨 일 있어?', '우아, 꼬 쭈옌 지 하 엠?'),
            L('B', 'Vì em phải về quê, mai đám giỗ á.', '고향 가야 해서요, 내일 제삿날이에요.', '비 엠 파이 베 꿰, 마이 담 조 아.'),
            L('A', 'Vậy à, thôi để hôm khác cũng được.', '그렇구나, 그럼 다음에 하자.', '버이 아, 토이 데 홈 칵 꿍 득.'),
            L('B', 'Dạ, anh đừng buồn nha. Em xin lỗi thiệt mà.', '서운해하지 마세요. 진짜 미안해요.', '자, 안 등 부온 냐. 엠 씬 로이 티엣 마.'),
            L('A', 'Không sao đâu, em về quê vui nha.', '괜찮아, 고향 잘 다녀와.', '콩 사오 더우, 엠 베 꿰 부이 냐.'),
            L('B', 'Cảm ơn anh hiểu cho em nghen!', '이해해줘서 고마워요!', '깜 언 안 히에우 쩌 엠 응엔!'),
        ],
    },
    {
        'id': 9, 'topic': '취미·칭찬', 'title': '취미 묻고 칭찬하기',
        'targets': ['vậy', 'hả', 'đó', 'nha', 'chứ', 'ha', 'á',
                    'gì', 'thích', 'với', 'nhất', 'lắm', 'phải'],
        'lines': [
            L('A', 'Rảnh em hay làm gì vậy?', '한가할 때 보통 뭐 해?', '라인 엠 하이 람 지 버이?'),
            L('B', 'Dạ em thích nấu ăn với nghe nhạc.', '요리하고 음악 듣는 거 좋아해요.', '자 엠 틱 너우 안 버이 응에 냑.'),
            L('A', 'Vậy hả, em nấu món gì ngon nhất?', '그래? 무슨 음식 제일 잘해?', '버이 하, 엠 너우 몬 지 응온 녓?'),
            L('B', 'Em nấu phở ngon lắm đó anh.', '저 쌀국수 진짜 잘 끓여요.', '엠 너우 퍼 응온 람 도 안.'),
            L('A', 'Trời, nghe đã quá. Bữa nào nấu cho anh ăn nha?', '와, 좋다. 언제 한번 해줘.', '쩌이, 응에 다 꽈. 브어 나오 너우 쩌 안 안 냐?'),
            L('B', 'Được chứ, nhưng anh phải khen em nấu ngon ha.', '좋죠, 근데 맛있다고 칭찬해줘야 해요.', '득 쯔, 닁 안 파이 켄 엠 너우 응온 하.'),
            L('A', 'Chắc chắn rồi, em giỏi mà.', '당연하지, 너 잘하잖아.', '짝 짠 조이, 엠 조이 마.'),
            L('B', 'Anh khéo nói ghê á. Vui quá ha!', '말 참 잘하시네요. 기분 좋다!', '안 케오 노이 게 아. 부이 꽈 하!'),
        ],
    },
    {
        'id': 10, 'topic': '작별', 'title': '작별·연락처 주고받기',
        'targets': ['nha', 'đi', 'nè', 'nghen', 'chứ', 'hen',
                    'cho', 'rồi', 'lắm', 'số', 'gặp lại', 'lần sau'],
        'lines': [
            L('A', 'Trễ rồi, anh về nha em.', '늦었네, 나 갈게.', '쩨 조이, 안 베 냐 엠.'),
            L('B', 'Dạ, anh cho em xin số điện thoại đi.', '네, 전화번호 좀 알려주세요.', '자, 안 쩌 엠 씬 소 디엔 토아이 디.'),
            L('A', 'Ừ, số anh nè. Em nhắn anh nha.', '응, 내 번호야. 문자해.', '으, 소 안 네. 엠 냔 안 냐.'),
            L('B', 'Dạ, mai em nhắn cho anh nghen.', '네, 내일 문자할게요.', '자, 마이 엠 냔 쩌 안 응엔.'),
            L('A', 'Cuối tuần gặp lại nữa chứ?', '주말에 또 볼 거지?', '꾸오이 뚜언 갑 라이 느어 쯔?'),
            L('B', 'Dạ chứ, em mong gặp anh lắm.', '당연하죠, 만나고 싶어요.', '자 쯔, 엠 몽 갑 안 람.'),
            L('A', 'Vậy hẹn em lần sau hen.', '그럼 다음에 봐.', '버이 헨 엠 런 사우 헨.'),
            L('B', 'Dạ, anh về cẩn thận nghen!', '네, 조심히 가세요!', '자, 안 베 껀 턴 응엔!'),
        ],
    },
]


def main():
    from viet_read_south import fix_read
    skip = 0
    for d in DIALOGUES:
        assert len(d['lines']) == 8, f"#{d['id']} 줄 수 {len(d['lines'])}"
        for ln in d['lines']:
            assert ln['read'], f"#{d['id']} 독음 누락: {ln['vi']}"
            ln['read'], ok = fix_read(ln['vi'], ln['read'])
            if not ok:
                skip += 1
                print(f'  [정렬X] {ln["vi"]} | {ln["read"]}')
    data = {
        '_note': ('R1 기초회화 = 상황 중심 8줄 다이얼로그 10개(80줄). 옛 100문장 통암기 대체. '
                  '남부 구어, 초보용. 각 줄 vi/ko/read(한글 독음). 종결사 15+기능어 9그룹 분산. '
                  'A=학습자(남), B=상대(여). ⚠️ 다이얼로그·독음 원어민 감수 전제.'),
        'target': '기능어+종결사를 맥락 속에서 듣고 따라하며 조합 능력 형성',
        'dialogues': DIALOGUES,
    }
    OUT.write_text(json.dumps(data, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print(f'다이얼로그 {len(DIALOGUES)}개 · {sum(len(d["lines"]) for d in DIALOGUES)}줄 · 독음 남부화(정렬실패 {skip})')


if __name__ == '__main__':
    main()
