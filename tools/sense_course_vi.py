#!/usr/bin/env python3
"""언어감각 익히기(일본어앱 sense_course 와 같은 꼴, 2026-11-18 사용자 지시 「일본어 앱만큼」) — 베트남어 남부판 원고 → assets/data/grammar/sense_course.json.

급마다 `memorize` 회차 1개(영상 자리 → 안내 한 줄 → 외울 대화 10줄, `{글자|번호}` = 베트남어·한국어 같은 색) + `ref` 참고 1개.
독음(rd)은 기존 회화의 낱말-독음 짝(tools/finalize_vi.py build_dict)으로 만들고 남부식 보정. 사전에 없는 낱말은 READ 에 적는다.
원고를 고치면 이 파일을 고치고 다시 돌린 뒤 `python3 tools/script_publish.py --publish`(앱은 다음 실행 때 받음).

  python3 tools/sense_course_vi.py
"""
import json
import re
import sys
from pathlib import Path

R = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(R / 'tools'))
from finalize_vi import build_dict, reading  # noqa: E402

READ = dict(x.split('=') for x in '''
hẻm=헴 quẹo=꿰오 chục=쭉 ổ=오 mía=미아 xíu=씨우 xoài=쏘아이 ký=끼 nhậu=녀우 bao=바오 xếp=쎕 rưỡi=르어이 sắp=샵 chiếu=찌에우
thẻ=테 thành=타인 viên=비엔 miễn=미엔 phí=피 khỏi=코이 tờ=떠 nuôi=누오이 mèo=메오 giùm=윰 thẳng=탕 làm=람 ơn=언
tại=따이 chở=쩌 xóm=쏨 ớt=엇 bằng=방 cứu=끄우 hên=헨 tổng=똥 đài=다이 cắp=깝 trả=짜 tài=따이 xế=쎄 tính=띤
grab=그랩 hò=호 hẹn=헨 nhạc=냑 tàu=따우 tắm=땀 vì=비 vũng=붕 ảnh=아인 chờ=쩌 phạt=팟 khen=켄 áo=아오 trắng=짱 kia=끼아 pin=삔 mình=민 bạn=반 ông=옹 bà=바 chú=쭈 cô=꼬 con=꼰
balo=바로 chai=짜이 chơi=쩌이 cân=껀 dùng=융 free=프리 giảm=얌 hóa=화 muộn=무온 mày=마이 nướng=느엉 ok=오께 phía=피어 rẽ=래 tìm=띰 đơn=던 đếm=뎀
'''.split())

P = '"\'“”().,!?…:;—-'
MARK = re.compile(r'\{([^|}]+)\|(\d+)\}')
plain = lambda s: MARK.sub(lambda m: m.group(1), s)  # noqa: E731

NOTE = '일부러 {0}을 설명하지 않았어요. 대화를 통째로 외우면 저절로 익히게 돼요.'

# (급 id, 급 이름, 회차 제목, 안내 대상, 대화[(누가, 베트남어, 한국어)], 한국어와 다른 곳, 참고[(머리, 팁, [(베트남어, 한국어)])])
LEVELS = [
    ('L1', '어순 익히기', '어순 익히기 (꾸미는 말은 뒤로)', '어순', [
        ('나', 'Cho em một ly {cà phê|1} {sữa|2} đá nha.', '{우유|2} {커피|1} 아이스 한 잔 주세요.'),
        ('점원', 'Anh lấy ly {lớn|1} hay ly {nhỏ|2}?', '{큰|1} 잔 드려요, {작은|2} 잔 드려요?'),
        ('나', 'Ly lớn. {Quán|1} {này|2} đẹp quá!', '큰 잔요. {이|2} {가게|1} 진짜 예뻐요!'),
        ('점원', '{Quán|1} {em|2} mới mở tuần trước.', '{제|2} {가게|1} 지난주에 막 열었어요.'),
        ('나', '{Nhạc|1} {Hàn|2} hả? Em thích lắm.', '{한국|2} {노래|1}네요? 저 진짜 좋아해요.'),
        ('점원', 'Anh là {người|1} {Hàn|2} hả?', '{한국|2} {사람|1}이세요?'),
        ('나', 'Dạ, {ngày|1} {đầu tiên|2} ở Sài Gòn.', '네, 사이공 {첫|2} {날|1}이에요.'),
        ('점원', 'Vậy {ly|1} {này|2} em mời anh.', '그럼 {이|2} {잔|1}은 제가 살게요.'),
        ('나', 'Trời, {người|1} {Sài Gòn|2} dễ thương quá!', '와, {사이공|2} {사람|1}들 너무 다정해요!'),
        ('점원', 'Mai ghé nữa nha, {ly|1} {lớn|2} luôn!', '내일 또 와요, {큰|2} {잔|1}으로요!'),
    ], ['꾸미는 말은 뒤로 — cà phê sữa = 커피+우유 → 우유 커피, người Hàn = 사람+한국 → 한국 사람.',
        'này(이)·đó(그)·kia(저)도 명사 뒤 — quán này = 이 가게.',
        'em·anh 은 「나·너」 자리예요 — 2급(호칭)에서 익혀요.'], [
        ('명사 + 꾸미는 말', '한국어와 반대로, 꾸미는 말(맛·색·나라·재료)이 명사 뒤에 와요.',
         [('Em muốn ăn phở bò.', '소고기 쌀국수 먹고 싶어요.'), ('Cái áo trắng đẹp quá.', '하얀 옷 너무 예뻐요.')]),
        ('này · đó · kia  이·그·저', '가리키는 말도 명사 뒤. cái này = 이것, cái đó = 그것.',
         [('Quán này ngon lắm.', '이 가게 아주 맛있어요.'), ('Cái đó bao nhiêu?', '그거 얼마예요?')]),
        ('của  ~의', '가진 사람도 뒤에. 말할 땐 của 를 자주 빼요.',
         [('Điện thoại tui hết pin rồi.', '내 휴대폰 배터리 다 됐어.'), ('Nhà của bạn ở đâu?', '친구 집은 어디야?')]),
    ]),
    ('L2', '호칭 익히기', '호칭 익히기 (나·너는 관계로)', '호칭', [
        ('나', '{Cô|1} ơi, {cô|1} bán xoài hông?', '{아주머니|1}, 망고 파세요?'),
        ('아주머니', 'Có nè {con|2}. {Con|2} mua mấy ký?', '있지, {얘야|2}. 몇 킬로 살래?'),
        ('나', 'Dạ, {con|2} lấy một ký.', '네, {저|2} 1킬로 살게요.'),
        ('아주머니', '{Con|2} người Hàn hả? Đẹp trai ghê!', '{너|2} 한국 사람이야? 잘생겼네!'),
        ('나', 'Dạ, {cô|1} khen {con|2} hoài!', '에이, {아주머니|1}가 {저|2}를 자꾸 칭찬하시네요!'),
        ('아주머니', '{Em|3} ơi, lấy túi cho {anh|4} nè.', '{얘|3}야, 이 {오빠|4}한테 봉지 줘.'),
        ('딸', 'Dạ, {anh|4} cầm đi.', '네, {오빠|4} 받아요.'),
        ('나', 'Cảm ơn {em|3}. {Em|3} mấy tuổi?', '고마워. {너|3}는 몇 살이야?'),
        ('딸', '{Em|3} mười sáu. Còn {anh|4}?', '{저|3}는 열여섯이요. {오빠|4}는요?'),
        ('나', '{Anh|4} hai lăm. Mai {anh|4} ghé nữa nha!', '{오빠|4}는 스물다섯. 내일 또 올게!'),
    ], ['cô·con — 아주머니 앞에서 나 = con(자식뻘), 너 = cô.',
        'anh·em — 형·오빠뻘이면 anh, 동생뻘이면 em. 같은 사람이 상대에 따라 anh 도 되고 con 도 돼요.',
        '남부에선 친구끼리 tui(나)·ông(너, 남)·bà(너, 여)도 많이 써요.'], [
        ('anh · chị · em', '나이로 정해요. 손위 남자 anh, 손위 여자 chị, 손아래 em. 「나」도 이 말로 불러요.',
         [('Anh ơi, cho em hỏi chút.', '저기요(형/오빠), 뭐 좀 물어볼게요.'), ('Chị đợi em chút nha.', '언니(누나) 잠깐만 기다려요.')]),
        ('cô · chú · con', '부모뻘 어른은 cô(여)·chú(남), 그 앞에서 나는 con.',
         [('Chú ơi, con xuống đây.', '아저씨, 저 여기서 내릴게요.'), ('Cô khỏe hông?', '아주머니 잘 지내세요?')]),
        ('tui · ông · bà · bạn', '친구끼리 남부식. tui = 나, ông/bà = 너(남/여). 처음 보는 또래는 bạn.',
         [('Tui đói rồi, ông ăn chưa?', '나 배고파, 너 밥 먹었어?'), ('Bạn tên gì?', '이름이 뭐예요?')]),
    ]),
    ('L3', '종결사 익히기', '종결사 익히기 (말끝에 기분을)', '말끝', [
        ('친구', 'Tối nay đi nhậu {hông|1}?', '오늘 밤 한잔하러 갈{래|1}?'),
        ('나', 'Mệt quá, thôi {đi|2}.', '너무 피곤해, 됐{어|2}.'),
        ('친구', 'Đi {mà|3}! Tui bao {nè|4}.', '가{자아|3}! 내가 쏠{게|4}.'),
        ('나', 'Thiệt {hả|5}? Ông bao thiệt {hả|5}?', '진짜{야|5}? 네가 진짜 사{는 거야|5}?'),
        ('친구', 'Thiệt {chớ|6}! Đi lẹ {lên|7}.', '진짜{지|6}! 빨리 {와|7}.'),
        ('나', 'Vậy chờ tui chút {nha|8}.', '그럼 조금만 기다려{줘|8}.'),
        ('친구', 'Sao lâu {vậy|9}?', '왜 이렇게 오래 걸{려|9}?'),
        ('나', 'Tui tắm xong {rồi|10} nè.', '샤워 다 했{어|10}.'),
        ('친구', 'Ghê {vậy|9}! Đi hẹn hò {hả|5}?', '대단하{네|9}! 데이트 가{냐|5}?'),
        ('나', 'Ông bao mà, phải đẹp {chớ|6}!', '네가 쏘는 건데, 멋있어야{지|6}!'),
    ], ['hông — 남부식 「~할래?/~아니?」(북부 không).',
        'nha — 부드러운 「~해 줘/~할게」(북부 nhé).',
        'chớ — 「~지!」 당연함(북부 chứ). vậy — 「~네/~해?」 놀람·질문(북부 thế).'], [
        ('hông?  ~할래? / ~야?', '예·아니오 질문 끝에. 북부 không 의 남부 말.',
         [('Ăn cơm hông?', '밥 먹을래?'), ('Mệt hông?', '피곤해?')]),
        ('nha  ~해 줘 / ~할게', '말을 부드럽게. 부탁·약속 끝에.',
         [('Mai gặp nha.', '내일 봐.'), ('Chờ em chút nha.', '잠깐만 기다려 줘.')]),
        ('hả · vậy  ~야? / ~네', '놀라서 되물을 때 hả, 감탄·궁금 vậy.',
         [('Thiệt hả?', '진짜야?'), ('Sao đông vậy?', '왜 이렇게 붐벼?')]),
        ('chớ · mà  ~지! / ~잖아', 'chớ 는 당연함, mà 는 반박·조름.',
         [('Được chớ!', '되지!'), ('Đi mà!', '가자~!')]),
    ]),
    ('L4', '때 말하기', '때 말하기 (đang·đã·sẽ·rồi·chưa)', '때를 나타내는 말', [
        ('친구', 'Ông {đang|1} làm gì?', '너 뭐 하{고 있어|1}?'),
        ('나', 'Tui {đang|1} xếp hàng mua bánh mì.', '반미 사려고 줄 서{고 있어|1}.'),
        ('친구', 'Ông ăn sáng {chưa|2}?', '아침 먹{었어|2}?'),
        ('나', '{Chưa|2}. Ăn xong tui {sẽ|3} qua.', '{아직|2}. 먹고 나서 갈{게|3}.'),
        ('친구', 'Phim chiếu {rồi|4} đó!', '영화 벌써 시작{했어|4}!'),
        ('나', 'Hả? Tui tưởng mười giờ mà.', '어? 열 시인 줄 알았는데.'),
        ('친구', 'Bây giờ mười giờ rưỡi {rồi|4}!', '지금 벌써 열 시 반이{야|4}!'),
        ('나', 'Trời ơi, tui {sắp|5} tới.', '세상에, {곧|5} 도착해.'),
        ('친구', 'Ông {đã|6} nói câu đó ba lần {rồi|4}.', '그 말 벌써 세 번 했{어|6}{(이미)|4}.'),
        ('나', 'Lần này thiệt. Tui {đang|1} chạy nè!', '이번엔 진짜야. 지금 뛰{고 있어|1}!'),
    ], ['동사는 안 변해요 — 앞에 đang(~하는 중)·đã(~했다)·sẽ(~할 것)·sắp(곧)을 붙여요.',
        'rồi — 문장 끝 「벌써/이미 ~했어」. 말할 땐 đã 보다 rồi 를 훨씬 자주 써요.',
        'chưa — 「~했어?」 질문 끝, 대답이면 「아직」.'], [
        ('đang  ~하는 중', '지금 하고 있는 일.', [('Em đang ăn cơm.', '저 밥 먹고 있어요.'), ('Trời đang mưa.', '비가 오고 있어요.')]),
        ('đã … rồi  ~했다', '끝난 일. 말할 땐 rồi 하나만 써도 돼요.', [('Tui ăn rồi.', '나 먹었어.'), ('Anh đã tới rồi.', '저 도착했어요.')]),
        ('sẽ · sắp  ~할 거 / 곧', '앞으로의 일. sắp 은 곧.', [('Mai em sẽ đi Vũng Tàu.', '내일 붕따우에 갈 거예요.'), ('Xe sắp tới.', '차 곧 와요.')]),
        ('chưa  아직', '「~했어?」 질문(… chưa?)과 「아직」 대답.', [('Ăn chưa?', '먹었어?'), ('Chưa, đói quá.', '아직, 너무 배고파.')]),
    ]),
    ('L5', '아니라고, 묻기', '부정과 질문 (có … hông · không · chưa)', '부정과 질문', [
        ('점원', 'Anh {có|1} lấy túi {hông|1}?', '봉투 필요하{세요|1}?'),
        ('나', '{Không|2} cần, cảm ơn.', '필요 {없어요|2}, 고마워요.'),
        ('점원', 'Anh {có|1} thẻ thành viên {hông|1}?', '회원 카드 있으{세요|1}?'),
        ('나', 'Dạ {hông|2} có.', '아뇨, {없어요|2}.'),
        ('점원', 'Làm thẻ {hông|1}? Miễn phí đó.', '카드 만드실{래요|1}? 무료예요.'),
        ('나', 'Thôi khỏi. Em ở có một tuần à.', '괜찮아요. 일주일만 있어요.'),
        ('점원', 'Anh {có|1} số điện thoại {hông|1}?', '전화번호 있으{세요|1}?'),
        ('나', 'Có. Nhưng {chưa|3} có sim Việt.', '있어요. 근데 베트남 유심은 {아직 없어요|3}.'),
        ('점원', 'Vậy mua sim luôn {hả|4}?', '그럼 유심도 같이 사{실래요|4}?'),
        ('나', 'Trời, em vô mua nước {thôi|5} mà!', '세상에, 저 물만 사러 왔을 {뿐|5}인데요!'),
    ], ['có … hông? — 「~해요?/~있어요?」 기본 질문(북부 có … không?).',
        'không/hông — 동사 앞에 놓으면 「안·없어」.',
        'chưa — 「아직 안」. thôi — 끝에 붙으면 「~만/~뿐」.'], [
        ('có … hông?  ~해요?', '예·아니오 질문의 틀. 대답은 Có(네)/Hông(아뇨).',
         [('Anh có đói hông?', '배고프세요?'), ('Có, đói lắm.', '네, 아주 고파요.')]),
        ('không · hông  안 · 없다', '동사·형용사 앞에.', [('Em không biết.', '저 몰라요.'), ('Hông cay đâu.', '하나도 안 매워.')]),
        ('chưa  아직 안', '언젠가 할 일이 아직이면.', [('Em chưa đi Đà Lạt.', '달랏에 아직 안 가 봤어요.'), ('Xe chưa tới.', '차가 아직 안 왔어요.')]),
    ]),
    ('L6', '세는 말 익히기', '세는 말 익히기 (ly·ổ·tờ·con)', '세는 말', [
        ('나', 'Chị ơi, cho em hai {ổ|1} bánh mì.', '언니, 반미 두 {개|1} 주세요.'),
        ('상인', 'Thêm hai {ly|2} nước mía hông?', '사탕수수 주스 두 {잔|2}도요?'),
        ('나', 'Một {ly|2} thôi. {Bao nhiêu|3} tiền?', '한 {잔|2}만요. {얼마|3}예요?'),
        ('상인', 'Bốn chục ngàn.', '4만 동이요.'),
        ('나', 'Em có {tờ|4} năm trăm thôi.', '50만 동짜리 {한 장|4}밖에 없어요.'),
        ('상인', 'Trời, sáng sớm mà! Có {tờ|4} nhỏ hông?', '아이고, 아침부터! 작은 {거|4} 없어요?'),
        ('나', 'Em có {mấy|5} {tờ|4} hai chục.', '2만 동짜리 {몇|5} {장|4} 있어요.'),
        ('상인', 'Đưa hai {tờ|4} đây.', '두 {장|4} 줘요.'),
        ('나', 'Chị nuôi {mấy|5} {con|6} mèo vậy?', '고양이 {몇|5} {마리|6} 키워요?'),
        ('상인', 'Ba {con|6}. Muốn một {con|6} hông?', '세 {마리|6}. 한 {마리|6} 줄까요?'),
    ], ['수 + 세는 말 + 명사 — hai ổ bánh mì(빵 두 개). 한국어처럼 「개·잔·마리」가 있지만 앞에 와요.',
        'ly 잔 · tô 그릇 · ổ (빵) 개 · tờ 장 · con 마리 · cái 개(물건).',
        'mấy — 몇(작은 수) · bao nhiêu — 얼마(값·큰 수).'], [
        ('수 + 세는 말 + 명사', '한국어 「커피 두 잔」 → 베트남어 「두 잔 커피」(hai ly cà phê).',
         [('Cho em hai ly trà đá.', '아이스티 두 잔 주세요.'), ('Một tô phở bò.', '소고기 쌀국수 한 그릇.')]),
        ('con · cái', '동물·움직이는 것은 con, 물건은 cái.', [('Con chó này dễ thương.', '이 강아지 귀엽다.'), ('Cái này bao nhiêu?', '이거 얼마예요?')]),
        ('mấy · bao nhiêu', '몇 개 vs 얼마.', [('Mấy người?', '몇 명이에요?'), ('Bao nhiêu tiền?', '얼마예요?')]),
    ]),
    ('L7', '부탁하고 권하기', '부탁하고 권하기 (cho · giùm · đi · được hông)', '부탁하는 말', [
        ('나', 'Anh ơi, {cho|1} em xuống đầu hẻm.', '기사님, 골목 입구에서 내려 {주세요|1}.'),
        ('기사', 'Mưa lớn quá, để anh chạy vô {giùm|2}.', '비가 너무 와서 안까지 들어가 {줄게요|2}.'),
        ('나', 'Dạ, cảm ơn anh. Chạy chậm {thôi|3} nha.', '네, 고마워요. 천천히{만|3} 가 주세요.'),
        ('기사', 'Hẻm nhỏ, em chỉ đường {được hông|4}?', '골목이 좁은데 길 좀 알려 줄 {수 있어요|4}?'),
        ('나', 'Dạ được. Quẹo trái {đi|5} anh.', '네. 왼쪽으로 {도세요|5}.'),
        ('기사', 'Rồi. Giờ sao?', '됐어요. 이제 어떻게?'),
        ('나', 'Đi thẳng {đi|5}... à, quẹo phải!', '직진{하세요|5}... 아, 오른쪽이요!'),
        ('기사', 'Em {làm ơn|6} nói sớm {giùm|2} anh!', '{제발|6} 미리 좀 말해 {줘요|2}!'),
        ('나', 'Xin lỗi anh. Em {gửi|1} thêm hai chục.', '죄송해요. 2만 동 더 {드릴게요|1}.'),
        ('기사', 'Thôi khỏi. Lần sau chỉ đúng {nha|7}!', '됐어요. 다음엔 길 똑바로 알려 {줘요|7}!'),
    ], ['cho em … — 「제가 ~하게 해 주세요」 부탁의 기본(cho em xuống = 내려 주세요).',
        'giùm — 「~해 줘(대신)」, 남부에서 아주 많이 써요(북부 hộ).',
        'đi — 문장 끝 「~해!/~하세요」 권유·재촉. được hông? — 「~돼요?/~할 수 있어요?」.'], [
        ('cho em …  ~ 주세요', '주문·부탁. cho em + 물건 / cho em + 동사.',
         [('Cho em ly trà đá.', '아이스티 한 잔 주세요.'), ('Cho em hỏi chút.', '뭐 좀 여쭤볼게요.')]),
        ('… giùm  ~해 줘', '남이 대신 해 주길 부탁.', [('Chụp hình giùm em nha.', '사진 좀 찍어 주세요.'), ('Mở cửa giùm tui.', '문 좀 열어 줘.')]),
        ('… đi  ~해!', '권유·재촉. 친한 사이나 가벼운 말.', [('Ăn đi!', '먹어!'), ('Đi lẹ đi!', '빨리 가자!')]),
        ('… được hông?  ~돼요?', '허락·가능을 물을 때.', [('Ngồi đây được hông?', '여기 앉아도 돼요?'), ('Bớt chút được hông?', '좀 깎아 줄 수 있어요?')]),
    ]),
    ('L8', '이유와 조건', '이유와 조건 (vì … nên · nếu … thì · mà)', '이유와 조건', [
        ('친구', 'Sao hôm qua ông hông tới?', '어제 왜 안 왔어?'),
        ('나', '{Vì|1} trời mưa {nên|2} tui ở nhà.', '비가 왔{거든|1}. {그래서|2} 집에 있었어.'),
        ('친구', 'Mưa có chút xíu {mà|3}!', '비 조금 왔{잖아|3}!'),
        ('나', '{Tại|4} tui hông có áo mưa.', '우비가 없었던 {탓이야|4}.'),
        ('친구', '{Nếu|5} ông nói {thì|6} tui chở rồi.', '말{했으면|5} {그럼|6} 내가 태워 줬지.'),
        ('나', 'Vậy {thì|6} mai chở tui đi làm nha.', '{그럼|6} 내일 출근길에 태워 줘.'),
        ('친구', 'Mai {thì|6} hông được.', '내일{은|6} 안 돼.'),
        ('나', 'Sao vậy?', '왜?'),
        ('친구', '{Vì|1} mai tui hẹn bạn gái.', '내일 여자친구랑 약속 있{거든|1}.'),
        ('나', 'Vậy {thì|6} tui đi chung luôn!', '{그럼|6} 나도 같이 갈게!'),
    ], ['vì … nên … — 「~해서, 그래서」 이유를 앞뒤로 두 번 말해요. 한국어는 한 번(~해서)이면 되지만 베트남어는 둘 다 자주 붙여요.',
        'nếu … thì … — 「만약 ~하면, 그러면」. thì 는 「~은/는」처럼 짚을 때도(mai thì = 내일은).',
        'tại — 「~ 탓에」 핑계. mà — 끝에 붙으면 「~잖아!」.'], [
        ('vì … nên …  ~해서', '이유 → 결과. 둘 중 하나만 써도 돼요.',
         [('Vì kẹt xe nên em tới trễ.', '차가 막혀서 늦었어요.'), ('Mệt nên tui ngủ sớm.', '피곤해서 일찍 잤어.')]),
        ('nếu … thì …  ~하면', '조건. thì 뒤가 결과.', [('Nếu mưa thì ở nhà.', '비 오면 집에 있자.'), ('Nếu rảnh thì gọi em nha.', '시간 나면 전화해 줘요.')]),
        ('… mà  ~잖아', '이미 아는 걸 짚을 때.', [('Em nói rồi mà!', '내가 말했잖아!'), ('Ngon mà!', '맛있잖아!')]),
    ]),
    ('L9', '비교와 정도', '비교와 정도 (quá · hơn · nhất · hơi)', '비교하는 말', [
        ('나', 'Phở ở đây ngon {quá|1}!', '여기 쌀국수 {진짜|1} 맛있다!'),
        ('친구', 'Ngon {hơn|2} quán hôm qua hả?', '어제 가게{보다|2} 맛있어?'),
        ('나', 'Ngon {hơn|2} nhiều. Mà {hơi|3} cay.', '훨씬 {더|2} 맛있어. 근데 {좀|3} 매워.'),
        ('친구', 'Cay {lắm|4} hả? Tui thấy bình thường.', '{많이|4} 매워? 난 그냥 그런데.'),
        ('나', 'Ông ăn cay giỏi {nhất|5} xóm mà.', '너는 동네에서 매운 거 {제일|5} 잘 먹잖아.'),
        ('친구', 'Còn ông ăn nhiều {nhất|5} xóm.', '너는 동네에서 {제일|5} 많이 먹고.'),
        ('나', 'Tô này {bằng|6} hai tô hôm qua đó.', '이 그릇 어제 두 그릇{만 해|6}.'),
        ('친구', 'Vậy sao ông ăn hết rồi?', '근데 왜 벌써 다 먹었어?'),
        ('나', 'Tại ngon {quá|1} chớ sao!', '{너무|1} 맛있으니까 그렇지!'),
        ('친구', 'Kêu thêm tô nữa hông?', '한 그릇 더 시킬래?'),
    ], ['quá — 「너무/정말」 형용사 뒤. lắm 도 「아주」지만 질문·부정에서 자주.',
        'hơn — 「~보다 더」 형용사 뒤(ngon hơn = 더 맛있다). nhất — 「제일」(ngon nhất).',
        'hơi — 「좀/약간」 형용사 앞. bằng — 「~만큼」.'], [
        ('… quá · … lắm  정말 · 아주', '형용사 뒤. 감탄은 quá.', [('Nóng quá!', '너무 더워!'), ('Hông xa lắm.', '별로 안 멀어요.')]),
        ('… hơn  더', 'A + 형용사 + hơn + B = A 가 B 보다 더 ~.', [('Hôm nay mát hơn hôm qua.', '오늘이 어제보다 시원해요.'), ('Cái này rẻ hơn.', '이게 더 싸요.')]),
        ('… nhất  제일', '형용사 뒤.', [('Quán này ngon nhất.', '이 가게가 제일 맛있어요.'), ('Em thích màu xanh nhất.', '파란색을 제일 좋아해요.')]),
        ('hơi …  좀', '형용사 앞. 「좀 ~하네」.', [('Hơi mắc.', '좀 비싸네요.'), ('Phòng hơi nhỏ.', '방이 좀 작아요.')]),
    ]),
    ('L10', '당하고 받기', '당하고 받기 (bị · được · xong)', '당하고 받는 말', [
        ('친구', 'Sao mặt buồn vậy?', '왜 얼굴이 우울해?'),
        ('나', 'Tui {bị|1} mất điện thoại rồi.', '휴대폰을 잃어버{렸어|1}.'),
        ('친구', 'Trời! {Bị|1} ăn cắp hả?', '헐! 도둑{맞았어|1}?'),
        ('나', 'Hông. Tui để quên trên Grab.', '아니. 그랩에 두고 내렸어.'),
        ('친구', 'Gọi tổng đài {được|2} hông?', '고객센터에 전화할 수 {있어|2}?'),
        ('나', 'Gọi {xong|3} rồi. Họ nói chờ chút.', '전화 다 {했어|3}. 조금 기다리래.'),
        ('친구', 'Ông {được|4} trả lại chưa?', '돌려{받았어|4}?'),
        ('나', '{Được|4} rồi! Anh tài xế mang tới nè.', '{받았어|4}! 기사님이 가져다 줬어.'),
        ('친구', 'Hên ghê! Ông {được|4} ảnh cứu đó.', '운 좋다! 그 기사님 덕분에 살았네({받은|4} 거야).'),
        ('나', 'Ừ, mà tui {bị|1} tính thêm tiền chờ!', '응, 근데 대기 요금을 {물었어|1}!'),
    ], ['bị — 안 좋은 일을 「당하다」(bị mất·bị phạt). được — 좋은 일을 「받다·되다」(được khen·được trả).',
        'được 이 동사 뒤면 「~할 수 있다」(gọi được).',
        'xong — 「다 ~했다」(ăn xong·gọi xong).'], [
        ('bị …  당하다', '싫은 일. 한국어는 「~맞다·~당하다」 또는 그냥 과거형.', [('Em bị cảm.', '감기 걸렸어요.'), ('Tui bị phạt rồi.', '벌금 물었어.')]),
        ('được …  받다', '좋은 일.', [('Em được khen.', '칭찬받았어요.'), ('Tui được nghỉ.', '나 쉬게 됐어.')]),
        ('… được  ~할 수 있다', '동사 뒤에 오면 가능.', [('Em nói tiếng Việt được.', '베트남어 할 수 있어요.'), ('Ăn cay được hông?', '매운 거 먹을 수 있어요?')]),
        ('… xong  다 ~했다', '끝냄.', [('Ăn xong rồi.', '다 먹었어.'), ('Làm xong chưa?', '다 했어?')]),
    ]),
]


def rd_of(tl, D, miss):
    return reading(plain(tl), D, miss)


# 북부판 문장에서 손으로 정한 것(북부 영상 문장과 맞춤): 부모에게 답 = vâng, 반미 세는 말 = cái, 지명은 북쪽 것
NORTH_FIX = [('Dạ {con|2} ra đây rồi.', 'Vâng, {con|2} ra đây rồi ạ.'), ('{ổ|1}', '{cái|1}'), ('ổ bánh mì', 'cái bánh mì'), ('Vũng Tàu', 'Hạ Long'), ('mấy ký', 'mấy cân'), ('hai ký', 'hai cân')]
NORTH_READ = {'tao': '따오', 'tắc': '딱', 'cân': '껀', 'cốc': '꼭', 'vâng': '벙', 'hạ': '하', 'long': '롱', 'bát': '밧', 'quả': '꾸아', 'lợn': '런', 'đấy': '더이', 'nhỉ': '니', 'muộn': '무온', 'bố': '보', 'ấy': '어이', 'ơ': '어', 'ngõ': '응오',
              'tầng': '떵', 'nghìn': '응인', 'mũ': '무', 'thìa': '티어', 'béo': '배오', 'ngã': '응아', 'thuyền': '투옌', 'tìm': '띰', 'mãi': '마이', 'đỗ': '도', 'rẽ': '래', 'dùng': '융', 'ngô': '응오', 'lễ': '레', 'tớ': '떠'}


def add_north(s, D, miss, rough=False):
    """문장에 북부판(tl_n·rd_n)을 붙인다 — 남부와 글자가 같으면 독음만 북부식으로."""
    from north_words_vi import north
    from finalize_vi import north_read
    tl = s['tl']
    if rough:   # mày 와 짝이 되는 말은 북부에서 tao
        tl = re.sub(r'\btui\b', 'tao', tl); tl = re.sub(r'\bTui\b', 'Tao', tl)
    for a, b in NORTH_FIX:
        tl = tl.replace(a, b)
    tl = north(tl)
    rd = north_read(plain(tl), reading(plain(tl), D, miss))
    if tl != s['tl']:
        s['tl_n'] = tl
    if rd != s['rd']:
        s['rd_n'] = rd
    return s


def main():
    D = build_dict()
    D.update(READ)
    for k, v in NORTH_READ.items():
        D.setdefault(k, v)
    miss = set()
    levels = []
    gp = R / 'data/review/sense/grok_talk.json'  # Grok 이 새로 쓴 외울 대화(tools/grok_sense_vi.py take) — 있으면 그것을 쓴다
    grok = json.loads(gp.read_text(encoding='utf-8')) if gp.exists() else {}
    for lid, ltitle, title, what, talk, foot, ref in LEVELS:
        talk = [tuple(x) for x in grok.get(lid, talk)]
        sents = [{'who': w, 'tl': tl, 'rd': rd_of(tl, D, miss), 'ko': ko} for w, tl, ko in talk]
        mem = {'id': f'{lid}-talk', 'title': title, 'kind': 'memorize', 'video': '', 'note': NOTE.format(what), 'sentences': sents, 'footnotes': foot}
        pts = [{'head': h, 'tip': tip, 'sentences': [{'tl': a, 'rd': rd_of(a, D, miss), 'ko': b} for a, b in ss]} for h, tip, ss in ref]
        rough = any(re.search(r'\bm[àầ]y\b', x['tl'].lower()) for x in sents)
        for x in sents:
            add_north(x, D, miss, rough)
        for x in [y for p in pts for y in p['sentences']]:
            add_north(x, D, miss)
        levels.append({'id': lid, 'title': ltitle, 'lessons': [mem, {'id': f'{lid}-ref', 'kind': 'ref', 'title': f'{ltitle} 한눈에', 'points': pts}]})
        for s in sents:
            a, b = MARK.findall(s['tl']), MARK.findall(s['ko'])
            if {n for _, n in a} != {n for _, n in b}:
                print('표시 번호 다름', lid, s['tl'], '|', s['ko'])
    if miss:
        sys.exit('독음 없음(READ 에 추가): ' + ' '.join(sorted(miss)))
    out = R / 'assets/data/grammar/sense_course.json'
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps({'title': '언어감각 익히기', 'subtitle': '정규과정 · 영상 → 대화 통째로 외우기 → 참고', 'levels': levels},
                              ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print('씀', out.relative_to(R), '급', len(levels), '외울 문장', sum(len(l['lessons'][0]['sentences']) for l in levels))


if __name__ == '__main__':
    main()
