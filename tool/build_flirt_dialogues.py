# -*- coding: utf-8 -*-
"""루프3 플러팅 = 작업 상황 8줄 다이얼로그 10개(80줄) 생성.

옛 '플러팅 99문장 플래시카드'를 대체(루프1 포맷). 남부 구어, anh(A 남)→em(B 여).
클럽·카페·데이팅앱 등 첫 접촉~데이트 신청. 각 줄 vi/ko/read(한글 독음).
스키마=R2/R1 다이얼로그 호환 + targets. ⚠️ 원어민 감수 전제. 독음=남부 근사.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'assets/data/dialogues/vi_flirt_dialogues.json'


def L(sp, vi, ko, read):
    return {'sp': sp, 'vi': vi, 'ko': ko, 'read': read}


DIALOGUES = [
    {
        'id': 1, 'topic': '클럽', 'title': '클럽에서 첫 접근',
        'targets': ['quá', 'nha', 'đó', 'á', 'một', 'được không', 'nhất'],
        'lines': [
            L('A', 'Chào em, em nhảy đẹp quá trời!', '안녕, 너 춤 진짜 잘 추더라!', '짜오 엠, 엠 냐이 데쁘 꽈 쩌이!'),
            L('B', 'Hì, cảm ơn anh nha.', '히히, 고마워요.', '히, 깜 언 안 냐.'),
            L('A', 'Anh ngồi chung được không?', '같이 앉아도 돼?', '안 응오이 쭝 득 콩?'),
            L('B', 'Dạ được, anh ngồi đi.', '네 그래요, 앉으세요.', '자 득, 안 응오이 디.'),
            L('A', 'Em xinh nhất quán này đó.', '너 이 가게에서 제일 예뻐.', '엠 신 녓 꽌 나이 도.'),
            L('B', 'Anh khéo nói ghê á!', '말 참 잘하시네요!', '안 케오 노이 게 아!'),
            L('A', 'Anh mời em một ly nha?', '한 잔 살게, 괜찮아?', '안 머이 엠 못 리 냐?'),
            L('B', 'Dạ thôi, em uống nước thôi à.', '아니에요, 전 물만요.', '자 토이, 엠 우옹 느억 토이 아.'),
        ],
    },
    {
        'id': 2, 'topic': '카페', 'title': '카페에서 말 걸기',
        'targets': ['ơi', 'hả', 'nè', 'nha', 'được không', 'gì', 'quá'],
        'lines': [
            L('A', 'Em ơi, chỗ này ngồi được không?', '저기, 여기 앉아도 돼요?', '엠 어이, 쪼 나이 응오이 득 콩?'),
            L('B', 'Dạ được, anh ngồi tự nhiên.', '네 그럼요, 편히 앉으세요.', '자 득, 안 응오이 뜨 니엔.'),
            L('A', 'Em hay tới quán này hả?', '이 카페 자주 와요?', '엠 하이 떠이 꽌 나이 하?'),
            L('B', 'Dạ, em tới đây học bài hoài.', '네, 여기서 자주 공부해요.', '자, 엠 떠이 더이 헙 바이 호아이.'),
            L('A', 'Em học gì vậy, giỏi quá.', '뭐 공부해요? 대단하다.', '엠 헙 지 버이, 조이 꽈.'),
            L('B', 'Em học tiếng Hàn nè.', '한국어 공부해요.', '엠 헙 띠엥 한 네.'),
            L('A', 'Trùng hợp ghê, anh người Hàn nè!', '우연이네, 나 한국 사람이야!', '쭝 헙 게, 안 응어이 한 네!'),
            L('B', 'Thiệt hả? Vậy anh dạy em nha!', '진짜요? 그럼 가르쳐줘요!', '티엣 하? 버이 안 자이 엠 냐!'),
        ],
    },
    {
        'id': 3, 'topic': '데이팅앱', 'title': '데이팅앱 첫 메시지',
        'targets': ['nha', 'không', 'à', 'mà', 'ha', 'được', 'đã'],
        'lines': [
            L('A', 'Chào em, anh thấy hồ sơ em dễ thương nên nhắn nè.', '안녕, 프로필이 귀여워서 메시지했어.', '짜오 엠, 안 터이 호 서 엠 제 트엉 넨 냔 네.'),
            L('B', 'Dạ chào anh, cảm ơn anh nha.', '안녕하세요, 고마워요.', '자 짜오 안, 깜 언 안 냐.'),
            L('A', 'Em rảnh hay nhắn tin không?', '시간 날 때 문자 자주 해?', '엠 라인 하이 냔 띤 콩?'),
            L('B', 'Dạ em hay rep trễ lắm à.', '저 답장 늦게 해요.', '자 엠 하이 렙 쩨 람 아.'),
            L('A', 'Không sao, anh chờ em được.', '괜찮아, 기다릴 수 있어.', '콩 사오, 안 쩌 엠 득.'),
            L('B', 'Anh dẻo miệng ghê ha.', '입에 발린 말 잘하시네요.', '안 제오 미엥 게 하.'),
            L('A', 'Thiệt mà. Mình cà phê cuối tuần nha?', '진심이야. 주말에 커피할까?', '티엣 마. 민 까 페 꾸오이 뚜언 냐?'),
            L('B', 'Để em coi lịch đã nha anh.', '일정 좀 보고요.', '데 엠 꼬이 릭 다 냐 안.'),
        ],
    },
    {
        'id': 4, 'topic': '칭찬', 'title': '칭찬 주고받기',
        'targets': ['quá', 'lắm', 'mà', 'hả', 'đó', 'nha', 'thôi'],
        'lines': [
            L('A', 'Hôm nay em mặc đồ đẹp quá.', '오늘 옷 진짜 예쁘다.', '홈 나이 엠 막 도 데쁘 꽈.'),
            L('B', 'Dạ, em mới mua đó anh.', '이거 새로 산 거예요.', '자, 엠 머이 무어 도 안.'),
            L('A', 'Nụ cười em dễ thương lắm.', '미소가 진짜 귀여워.', '누 끄어이 엠 제 트엉 람.'),
            L('B', 'Anh nhìn cũng bảnh mà.', '오빠도 멋진데요.', '안 닌 꿍 바인 마.'),
            L('A', 'Vậy hả? Em làm anh quê rồi nè.', '그래? 너 때문에 부끄럽잖아.', '버이 하? 엠 람 안 꿰 조이 네.'),
            L('B', 'Hì, đừng có xạo nha.', '히, 거짓말 마요.', '히, 등 꼬 사오 냐.'),
            L('A', 'Anh nói thiệt lòng đó.', '진심으로 하는 말이야.', '안 노이 티엣 롱 도.'),
            L('B', 'Dạ, em tin anh một chút thôi à.', '조금만 믿을게요.', '자, 엠 띤 안 못 쭛 토이 아.'),
        ],
    },
    {
        'id': 5, 'topic': '번호', 'title': '번호 물어보기',
        'targets': ['được không', 'đã', 'nha', 'đâu', 'nè', 'cho', 'liền'],
        'lines': [
            L('A', 'Cho anh xin số em được không?', '번호 좀 알려줄 수 있어?', '쩌 안 신 소 엠 득 콩?'),
            L('B', 'Dạ… để em coi đã nha.', '음… 생각 좀 해볼게요.', '자… 데 엠 꼬이 다 냐.'),
            L('A', 'Anh hứa không spam đâu.', '스팸 안 보낼게, 약속.', '안 흐어 콩 스팸 더우.'),
            L('B', 'Hì, anh nói nghe cưng ghê.', '히, 말 귀엽게 하시네요.', '히, 안 노이 응에 끙 게.'),
            L('A', 'Vậy em cho anh nha?', '그럼 알려주는 거지?', '버이 엠 쩌 안 냐?'),
            L('B', 'Thôi được, số em nè.', '그래요, 제 번호예요.', '토이 득, 소 엠 네.'),
            L('A', 'Yes! Anh nhắn em liền nha.', '좋아! 바로 문자할게.', '예스! 안 냔 엠 리엔 냐.'),
            L('B', 'Dạ, nhớ lịch sự đó anh.', '네, 매너 지키세요.', '자, 녀 릭 스 도 안.'),
        ],
    },
    {
        'id': 6, 'topic': '클럽', 'title': '한잔·춤 권유',
        'targets': ['nè', 'hông', 'à', 'nha', 'mà', 'đi', 'thôi'],
        'lines': [
            L('A', 'Nhạc này hay nè, nhảy với anh hông?', '이 노래 좋다, 나랑 춤출래?', '냑 나이 하이 네, 냐이 버이 안 홍?'),
            L('B', 'Dạ em nhảy dở lắm à.', '저 춤 못 춰요.', '자 엠 냐이 저 람 아.'),
            L('A', 'Không sao, anh dắt em.', '괜찮아, 내가 리드할게.', '콩 사오, 안 잣 엠.'),
            L('B', 'Vậy anh đừng cười em nha.', '그럼 비웃지 마요.', '버이 안 등 끄어이 엠 냐.'),
            L('A', 'Anh đâu dám. Em đáng yêu mà.', '그럴 리가. 너 사랑스러운데.', '안 더우 잠. 엠 당 이에우 마.'),
            L('B', 'Anh dẻo thiệt đó!', '진짜 능청스럽네요!', '안 제오 티엣 도!'),
            L('A', 'Đi, một bài thôi nha.', '가자, 한 곡만.', '디, 못 바이 토이 냐.'),
            L('B', 'Thôi được, một bài thôi đó.', '좋아요, 딱 한 곡만요.', '토이 득, 못 바이 토이 도.'),
        ],
    },
    {
        'id': 7, 'topic': '스몰토크', 'title': '어디 살아·뭐 해',
        'targets': ['vậy', 'còn', 'à', 'gì', 'cho', 'đó', 'mấy'],
        'lines': [
            L('A', 'Em ở quận mấy vậy?', '몇 군에 살아?', '엠 어 꾸언 머이 버이?'),
            L('B', 'Dạ em ở Phú Nhuận. Còn anh?', '푸년에 살아요. 오빠는요?', '자 엠 어 푸 뉴언. 꼰 안?'),
            L('A', 'Anh ở quận 1, gần à.', '난 1군, 가까워.', '안 어 꾸언 못, 건 아.'),
            L('B', 'Vậy hả, gần xịt luôn.', '그래요? 완전 가깝네요.', '버이 하, 건 싯 루온.'),
            L('A', 'Em làm gì cho biết với.', '무슨 일 하는지 알려줘.', '엠 람 지 쩌 비엣 버이.'),
            L('B', 'Em làm spa, còn anh?', '저 스파에서 일해요, 오빠는?', '엠 람 스파, 꼰 안?'),
            L('A', 'Anh kinh doanh nhỏ thôi.', '작은 사업 해.', '안 낀 조아인 뇨 토이.'),
            L('B', 'Nghe ngầu đó anh!', '멋진데요!', '응에 응어우 도 안!'),
        ],
    },
    {
        'id': 8, 'topic': '데이트', 'title': '데이트 신청',
        'targets': ['không', 'vậy', 'nha', 'đâu', 'lắm', 'đó', 'ha'],
        'lines': [
            L('A', 'Tối mai em rảnh không?', '내일 저녁 시간 돼?', '또이 마이 엠 라인 콩?'),
            L('B', 'Dạ chắc rảnh, chi vậy anh?', '아마 한가해요, 왜요?', '자 짝 라인, 찌 버이 안?'),
            L('A', 'Mình đi ăn tối nha?', '같이 저녁 먹을까?', '민 디 안 또이 냐?'),
            L('B', 'Đi đâu vậy anh?', '어디 가는데요?', '디 더우 버이 안?'),
            L('A', 'Anh biết quán lẩu ngon lắm.', '맛있는 훠궈집 알아.', '안 비엣 꽌 러우 응온 람.'),
            L('B', 'Nghe hấp dẫn ha.', '솔깃하네요.', '응에 헙 전 하.'),
            L('A', 'Vậy chốt nha, anh đón em.', '그럼 정하자, 데리러 갈게.', '버이 쫏 냐, 안 던 엠.'),
            L('B', 'Dạ, em chờ anh đó!', '네, 기다릴게요!', '자, 엠 쩌 안 도!'),
        ],
    },
    {
        'id': 9, 'topic': '밀당', 'title': '밀당·장난',
        'targets': ['sao', 'đó', 'vậy', 'mà', 'được', 'đi', 'nha'],
        'lines': [
            L('A', 'Sao nãy giờ em ít nói vậy?', '아까부터 왜 말이 없어?', '사오 나이 저 엠 잇 노이 버이?'),
            L('B', 'Em đang thử anh đó.', '오빠 시험하는 중이에요.', '엠 당 트 안 도.'),
            L('A', 'Trời, thử gì mà hồi hộp vậy.', '이런, 뭘 시험해 긴장되게.', '쩌이, 트 지 마 호이 헙 버이.'),
            L('B', 'Coi anh kiên nhẫn cỡ nào.', '얼마나 인내심 있나 보려고요.', '꼬이 안 끼엔 년 꺼 나오.'),
            L('A', 'Anh chờ em cả đêm cũng được.', '밤새 기다려도 돼.', '안 쩌 엠 까 뎀 꿍 득.'),
            L('B', 'Xạo ghê, ai tin.', '거짓말, 누가 믿어요.', '사오 게, 아이 띤.'),
            L('A', 'Thiệt mà, anh lì lắm đó.', '진짜야, 나 끈질겨.', '티엣 마, 안 리 람 도.'),
            L('B', 'Hì, vậy ráng đi nha.', '히, 그럼 버텨봐요.', '히, 버이 장 디 냐.'),
        ],
    },
    {
        'id': 10, 'topic': '작별', 'title': '작별·다음 약속',
        'targets': ['nha', 'mà', 'ha', 'nghen', 'đi', 'lần sau', 'rồi'],
        'lines': [
            L('A', 'Trễ rồi, anh đưa em về nha.', '늦었네, 데려다줄게.', '쩨 조이, 안 드어 엠 베 냐.'),
            L('B', 'Dạ thôi, em tự về được mà.', '아니에요, 혼자 갈 수 있어요.', '자 토이, 엠 뜨 베 득 마.'),
            L('A', 'Anh lo cho em mà, đi chung đi.', '걱정돼서 그래, 같이 가자.', '안 로 쩌 엠 마, 디 쭝 디.'),
            L('B', 'Anh ga lăng ghê ha.', '매너 좋으시네요.', '안 가 랑 게 하.'),
            L('A', 'Mai anh nhắn em nha?', '내일 문자해도 돼?', '마이 안 냔 엠 냐?'),
            L('B', 'Dạ, nhắn em nghen.', '네, 문자하세요.', '자, 냔 엠 응엔.'),
            L('A', 'Tối nay vui ghê. Hẹn em lần sau.', '오늘 즐거웠어. 다음에 봐.', '또이 나이 부이 게. 헨 엠 런 사우.'),
            L('B', 'Dạ, anh về cẩn thận nha!', '네, 조심히 가요!', '자, 안 베 껀 턴 냐!'),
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
        '_note': ('루프3 플러팅 = 작업 상황 8줄 다이얼로그 10개(80줄). 옛 99문장 카드 대체(루프1 포맷). '
                  '남부 구어, anh(A 남)→em(B 여), 첫접촉~데이트. 각 줄 vi/ko/read. '
                  '⚠️ 다이얼로그·독음 원어민 감수 전제.'),
        'target': '플러팅 상황에서 종결사·기능어를 맥락으로 익히고 한글→베트남어 산출',
        'dialogues': DIALOGUES,
    }
    OUT.write_text(json.dumps(data, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print(f'플러팅 다이얼로그 {len(DIALOGUES)}개 · {sum(len(d["lines"]) for d in DIALOGUES)}줄 · 독음 남부화(정렬실패 {skip})')


if __name__ == '__main__':
    main()
