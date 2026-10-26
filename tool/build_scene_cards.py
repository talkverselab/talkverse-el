# -*- coding: utf-8 -*-
"""카페·펍·클럽 회화 플래시카드 200문장 생성 (대화문 아님, 자주 쓰는 단문).

카테고리 5 × 40 = 200. 각 문장: vi / ko / read(한글 독음) / cat / focus(문법·핵심단어).
남부 구어. 앞=한국어 → 뒤=베트남어+독음. 음성은 남부 여성 vbee(synth_scene_cards.py).
⚠️ 문장·독음 원어민 감수 전제(남부 근사).
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'assets/data/sentences/vi_scene_cards.json'

CATS = [
    ('cafe', '카페', '☕'),
    ('pub', '펍·바', '🍸'),
    ('club', '클럽', '🎧'),
    ('praise', '칭찬·리액션', '💗'),
    ('date', '번호·데이트', '📱'),
]


def C(cat, vi, ko, read, focus):
    return {'cat': cat, 'vi': vi, 'ko': ko, 'read': read, 'focus': focus}


CARDS = [
    # ── 카페 (cafe) 40 ──
    C('cafe', 'Em ơi, quán này có gì ngon?', '여기 뭐가 맛있어요?', '엠 어이, 꽌 나이 꼬 지 응온?', '의문사 gì'),
    C('cafe', 'Cho anh xem menu với.', '메뉴 좀 보여줘요.', '쩌 안 셈 메뉴 버이.', 'cho·với'),
    C('cafe', 'Anh gọi giùm em luôn nha.', '내가 같이 주문해줄게.', '안 고이 줌 엠 루온 냐.', 'giùm'),
    C('cafe', 'Em thích uống gì?', '뭐 마실래?', '엠 틱 우옹 지?', '의문 gì'),
    C('cafe', 'Ở đây cà phê ngon lắm.', '여기 커피 맛있어.', '어 더이 까 페 응온 람.', '강조 lắm'),
    C('cafe', 'Mình ngồi gần cửa sổ nha?', '창가 쪽에 앉을까?', '민 응오이 건 끄어 소 냐?', 'gần'),
    C('cafe', 'Anh mời em ly này.', '이 잔은 내가 살게.', '안 머이 엠 리 나이.', '지시 này'),
    C('cafe', 'Em uống được cà phê không?', '커피 마실 수 있어?', '엠 우옹 득 까 페 콩?', 'được…không'),
    C('cafe', 'Quán này yên tĩnh ghê.', '여기 조용하다.', '꽌 나이 옌 띤 게.', '감탄 ghê'),
    C('cafe', 'Anh thích chỗ này rồi đó.', '나 여기 마음에 들어.', '안 틱 쪼 나이 조이 도.', 'rồi·đó'),
    C('cafe', 'Em tới đây thường không?', '여기 자주 와?', '엠 떠이 더이 트엉 콩?', '빈도 thường'),
    C('cafe', 'Wifi ở đây mạnh không em?', '여기 와이파이 빨라?', '와이파이 어 더이 마인 콩 엠?', '형용사+không'),
    C('cafe', 'Anh chụp cho em tấm hình nha.', '사진 찍어줄게.', '안 쭙 쩌 엠 떰 힌 냐.', 'cho'),
    C('cafe', 'Em cười tự nhiên đi.', '자연스럽게 웃어봐.', '엠 끄어이 뜨 니엔 디.', '명령 đi'),
    C('cafe', 'Bánh ở đây ngọt vừa thôi.', '여기 케이크 적당히 달아.', '바인 어 더이 응옷 브어 토이.', 'thôi'),
    C('cafe', 'Anh gọi thêm ly nữa nha?', '한 잔 더 시킬까?', '안 고이 템 리 느어 냐?', 'thêm·nữa'),
    C('cafe', 'Em ngồi thoải mái đi.', '편하게 앉아.', '엠 응오이 토아이 마이 디.', 'đi'),
    C('cafe', 'Chỗ này hợp để nói chuyện ghê.', '여기 얘기하기 좋다.', '쪼 나이 헙 데 노이 쭈옌 게.', '목적 để'),
    C('cafe', 'Anh trả tiền rồi nha.', '계산 다 했어.', '안 짜 띠엔 조이 냐.', '완료 rồi'),
    C('cafe', 'Lần sau anh dẫn em quán khác.', '다음엔 다른 데 데려갈게.', '런 사우 안 전 엠 꽌 칵.', 'lần sau'),
    C('cafe', 'Em muốn ăn gì thêm không?', '뭐 더 먹을래?', '엠 무온 안 지 템 콩?', 'muốn'),
    C('cafe', 'Anh thấy em quen quen.', '너 낯이 익어.', '안 터이 엠 꾸언 꾸언.', 'thấy'),
    C('cafe', 'Ở đây view đẹp nha.', '여기 뷰 예쁘다.', '어 더이 뷰 데쁘 냐.', 'nha'),
    C('cafe', 'Mình chụp chung một tấm nha.', '같이 한 장 찍자.', '민 쭙 쭝 못 떰 냐.', '수 một'),
    C('cafe', 'Anh order cho em cà phê sữa nha.', '연유커피 시켜줄게.', '안 오더 쩌 엠 까 페 스어 냐.', 'cho'),
    C('cafe', 'Em ngồi đây bao lâu rồi?', '여기 앉은 지 얼마나 됐어?', '엠 응오이 더이 바오 러우 조이?', 'bao lâu rồi'),
    C('cafe', 'Anh thích không gian quán này.', '이 카페 분위기 좋아.', '안 틱 콩 잔 꽌 나이.', 'thích'),
    C('cafe', 'Trời mưa, ngồi thêm chút nha.', '비 온다, 좀 더 있자.', '쩌이 므어, 응오이 템 쭛 냐.', 'thêm'),
    C('cafe', 'Em rảnh thì mình ngồi lâu chút.', '시간 되면 좀 오래 있자.', '엠 라인 티 민 응오이 러우 쭛.', '조건 thì'),
    C('cafe', 'Anh kể em nghe chuyện này nha.', '이 얘기 해줄게.', '안 케 엠 응에 쭈옌 나이 냐.', 'nghe'),
    C('cafe', 'Em thử bánh này đi, ngon lắm.', '이 케이크 먹어봐, 맛있어.', '엠 트 바인 나이 디, 응온 람.', '명령 đi'),
    C('cafe', 'Cà phê đắng quá, em thêm đường nha.', '커피 써, 설탕 넣어.', '까 페 당 꽈, 엠 템 드엉 냐.', '강조 quá'),
    C('cafe', 'Anh ngồi đối diện cho dễ nói.', '얘기하기 편하게 맞은편에 앉을게.', '안 응오이 도이 지엔 쩌 제 노이.', 'cho'),
    C('cafe', 'Ở đây có ổ cắm không em?', '여기 콘센트 있어?', '어 더이 꼬 오 깜 콩 엠?', 'có…không'),
    C('cafe', 'Em muốn ngồi trong hay ngoài?', '안쪽 아니면 바깥쪽?', '엠 무온 응오이 쫑 하이 응와이?', '선택 hay'),
    C('cafe', 'Anh gọi ít đá thôi nha.', '얼음 적게 시킬게.', '안 고이 잇 다 토이 냐.', 'ít'),
    C('cafe', 'Uống xong mình đi dạo nha?', '다 마시고 산책할까?', '우옹 송 민 디 자오 냐?', 'xong'),
    C('cafe', 'Quán đóng cửa mấy giờ vậy?', '여기 몇 시에 닫아?', '꽌 동 끄어 머이 저 버이?', 'mấy giờ'),
    C('cafe', 'Anh vui khi ngồi với em.', '너랑 앉아 있으니 좋아.', '안 부이 키 응오이 버이 엠.', 'với'),
    C('cafe', 'Hôm nào mình cà phê nữa nha.', '언제 또 커피하자.', '홈 나오 민 까 페 느어 냐.', 'nữa'),

    # ── 펍·바 (pub) 40 ──
    C('pub', 'Em uống bia hay cocktail?', '맥주 아니면 칵테일?', '엠 우옹 비아 하이 칵테일?', '선택 hay'),
    C('pub', 'Cho anh hai chai bia nha.', '맥주 두 병 주세요.', '쩌 안 하이 짜이 비아 냐.', '수 hai'),
    C('pub', 'Mình cụng ly nào!', '건배하자!', '민 꿍 리 나오!', '청유 nào'),
    C('pub', 'Chúc em tối nay vui vẻ.', '오늘 밤 즐거워.', '쭉 엠 또이 나이 부이 베.', 'chúc'),
    C('pub', 'Em uống được mấy ly?', '몇 잔 마실 수 있어?', '엠 우옹 득 머이 리?', 'mấy'),
    C('pub', 'Anh gọi thêm đồ nhắm nha.', '안주 더 시킬게.', '안 고이 템 도 냠 냐.', 'thêm'),
    C('pub', 'Ở đây nhạc hay ghê.', '여기 음악 좋다.', '어 더이 냑 하이 게.', 'ghê'),
    C('pub', 'Em đừng uống nhanh quá.', '너무 빨리 마시지 마.', '엠 등 우옹 냐인 꽈.', '금지 đừng'),
    C('pub', 'Anh lo em say đó.', '너 취할까 봐 걱정돼.', '안 로 엠 사이 도.', '환기 đó'),
    C('pub', 'Uống từ từ thôi em.', '천천히 마셔.', '우옹 뜨 뜨 토이 엠.', 'thôi'),
    C('pub', 'Em thích bia hay rượu vang?', '맥주가 좋아 와인이 좋아?', '엠 틱 비아 하이 즈어우 방?', 'hay'),
    C('pub', 'Bar này chill ghê ha.', '이 바 분위기 좋다.', '바 나이 칠 게 하.', '동의 ha'),
    C('pub', 'Anh mời em ly cocktail này.', '이 칵테일 살게.', '안 머이 엠 리 칵테일 나이.', '지시 này'),
    C('pub', 'Em có hay đi bar không?', '바 자주 가?', '엠 꼬 하이 디 바 콩?', 'có…không'),
    C('pub', 'Nhạc này quẩy được nè.', '이 노래 신난다.', '냑 나이 꿔이 득 네.', 'nè'),
    C('pub', 'Anh không uống nhiều đâu.', '나 많이 안 마셔.', '안 콩 우옹 니에우 더우.', '부정 không…đâu'),
    C('pub', 'Em ngồi gần anh cho ấm.', '옆에 앉아, 따뜻하게.', '엠 응오이 건 안 쩌 엄.', 'cho'),
    C('pub', 'Tối nay anh bao hết nha.', '오늘 내가 다 낼게.', '또이 나이 안 바오 헷 냐.', 'hết'),
    C('pub', 'Say rồi anh đưa em về.', '취하면 데려다줄게.', '사이 조이 안 드어 엠 베.', 'rồi'),
    C('pub', 'Em cụng với anh một ly nha.', '나랑 한 잔 건배해.', '엠 꿍 버이 안 못 리 냐.', 'với'),
    C('pub', 'Bia ở đây lạnh đã ghê.', '여기 맥주 시원하다.', '비아 어 더이 라인 다 게.', 'ghê'),
    C('pub', 'Anh thích ngồi bar hơn club.', '클럽보다 바가 좋아.', '안 틱 응오이 바 헌 클럽.', '비교 hơn'),
    C('pub', 'Em kể chuyện đi, anh nghe.', '얘기해봐, 들을게.', '엠 케 쭈옌 디, 안 응에.', 'đi'),
    C('pub', 'Mình ra ngoài hóng gió chút nha.', '나가서 바람 좀 쐬자.', '민 자 응와이 홍 지오 쭛 냐.', 'chút'),
    C('pub', 'Em uống nước lọc xen kẽ nha.', '물도 중간중간 마셔.', '엠 우옹 느억 록 센 께 냐.', 'nha'),
    C('pub', 'Anh chưa say đâu, yên tâm.', '나 아직 안 취했어, 걱정 마.', '안 쯔어 사이 더우, 옌 떰.', 'chưa…đâu'),
    C('pub', 'Ly này ngọt, hợp gu em nè.', '이거 달아, 네 취향이야.', '리 나이 응옷, 헙 구 엠 네.', 'nè'),
    C('pub', 'Tối nay em xinh hơn mọi khi.', '오늘 평소보다 예뻐.', '또이 나이 엠 신 헌 모이 키.', '비교 hơn'),
    C('pub', 'Anh vui vì được gặp em.', '만나서 좋아.', '안 부이 비 득 갑 엠.', '이유 vì'),
    C('pub', 'Uống chút cho vui thôi mà.', '그냥 기분 좋게 한 잔.', '우옹 쭛 쩌 부이 토이 마.', 'mà'),
    C('pub', 'Em giữ đồ uống của mình nha.', '네 잔 잘 챙겨.', '엠 즈 도 우옹 꾸어 민 냐.', 'của'),
    C('pub', 'Anh gọi taxi cho em nha.', '택시 불러줄게.', '안 고이 딱시 쩌 엠 냐.', 'cho'),
    C('pub', 'Chỗ này đông ghê ha.', '여기 사람 많다.', '쪼 나이 동 게 하.', 'ha'),
    C('pub', 'Em muốn đổi quán khác không?', '다른 데로 옮길래?', '엠 무온 도이 꽌 칵 콩?', 'muốn'),
    C('pub', 'Anh chưa muốn về đâu.', '아직 가기 싫어.', '안 쯔어 무온 베 더우.', 'chưa…đâu'),
    C('pub', 'Tụi mình chụp một tấm nha.', '기념으로 한 장 찍자.', '뚜이 민 쭙 못 떰 냐.', 'một'),
    C('pub', 'Em say là anh biết liền.', '너 취하면 바로 알아.', '엠 사이 라 안 비엣 리엔.', 'là'),
    C('pub', 'Anh thích cách em cười.', '네 웃는 게 좋아.', '안 틱 까익 엠 끄어이.', 'cách'),
    C('pub', 'Mình chơi tới khuya luôn nha.', '늦게까지 놀자.', '민 쩌이 떠이 쿠야 루온 냐.', 'luôn'),
    C('pub', 'Về sớm không em, mai còn làm?', '일찍 갈까? 내일 일하잖아.', '베 섬 콩 엠, 마이 꼰 람?', 'còn'),

    # ── 클럽 (club) 40 ──
    C('club', 'Nhạc quẩy quá trời!', '음악 완전 신난다!', '냑 꿔이 꽈 쩌이!', '감탄 quá trời'),
    C('club', 'Nhảy với anh một bài đi!', '나랑 한 곡 춰!', '냐이 버이 안 못 바이 디!', 'đi'),
    C('club', 'Em nhảy đẹp quá!', '너 춤 잘 춘다!', '엠 냐이 데쁘 꽈!', 'quá'),
    C('club', 'Ở đây ồn quá, ra ngoài nha?', '너무 시끄러, 나갈까?', '어 더이 온 꽈, 자 응와이 냐?', 'quá'),
    C('club', 'Anh không nghe rõ, nói lớn chút.', '안 들려, 크게 말해.', '안 콩 응에 조, 노이 런 쭛.', '부정 không'),
    C('club', 'Em tên gì? Nói vào tai anh nè.', '이름 뭐야? 귀에 대고 말해.', '엠 텐 지? 노이 바오 따이 안 네.', 'nè'),
    C('club', 'Quẩy hết mình đi em!', '신나게 놀자!', '꿔이 헷 민 디 엠!', 'đi'),
    C('club', 'Anh giữ đồ cho em nha.', '짐 봐줄게.', '안 즈 도 쩌 엠 냐.', 'cho'),
    C('club', 'Em uống gì để anh lấy?', '뭐 마실래, 가져올게?', '엠 우옹 지 데 안 러이?', '목적 để'),
    C('club', 'Đừng đi lạc nha, bám anh nè.', '잃어버리지 마, 붙어 있어.', '등 디 락 냐, 밤 안 네.', '금지 đừng'),
    C('club', 'Nhạc này đỉnh thật!', '이 노래 최고다!', '냑 나이 딘 텃!', 'thật'),
    C('club', 'Em nhảy coi dễ thương ghê.', '춤추는 거 귀엽다.', '엠 냐이 꼬이 제 트엉 게.', 'ghê'),
    C('club', 'Mình ra khu vắng nói chuyện nha.', '조용한 데 가서 얘기하자.', '민 자 쿠 방 노이 쭈옌 냐.', 'nha'),
    C('club', 'Anh mệt rồi, nghỉ chút nha.', '나 지쳤어, 좀 쉬자.', '안 멧 조이, 응이 쭛 냐.', 'rồi'),
    C('club', 'Em có đi với bạn không?', '친구랑 왔어?', '엠 꼬 디 버이 반 콩?', 'có…không'),
    C('club', 'Để anh dẫn em ra sàn.', '플로어로 데려갈게.', '데 안 전 엠 자 산.', 'để'),
    C('club', 'Nóng quá, em uống nước nha.', '더워, 물 마셔.', '농 꽈, 엠 우옹 느억 냐.', 'quá'),
    C('club', 'Anh thích năng lượng của em.', '네 에너지가 좋아.', '안 틱 낭 르엉 꾸어 엠.', 'của'),
    C('club', 'Tụi mình selfie một tấm nha!', '셀카 한 장 찍자!', '뚜이 민 셀피 못 떰 냐!', 'một'),
    C('club', 'Em nhảy nữa không hay nghỉ?', '더 출래 아니면 쉴래?', '엠 냐이 느어 콩 하이 응이?', 'hay'),
    C('club', 'Ồn thế này nói chuyện mệt ghê.', '이렇게 시끄러우면 얘기 힘들다.', '온 테 나이 노이 쭈옌 멧 게.', 'ghê'),
    C('club', 'Anh chưa thấy ai quẩy như em.', '너처럼 노는 사람 처음 봐.', '안 쯔어 터이 아이 꿔이 니으 엠.', 'chưa'),
    C('club', 'Mình đổi qua bar yên hơn nha?', '조용한 바로 옮길까?', '민 도이 꽈 바 옌 헌 냐?', 'hơn'),
    C('club', 'Em cầm điện thoại cẩn thận nha.', '폰 조심히 챙겨.', '엠 껌 디엔 토아이 껀 턴 냐.', 'nha'),
    C('club', 'DJ này chơi hay thật đó.', '이 디제이 잘한다.', '지제이 나이 쩌이 하이 텃 도.', 'thật·đó'),
    C('club', 'Anh đứng đây đợi em nè.', '여기서 기다릴게.', '안 등 더이 더이 엠 네.', 'nè'),
    C('club', 'Em muốn về chưa, anh đưa.', '갈래? 데려다줄게.', '엠 무온 베 쯔어, 안 드어.', 'chưa'),
    C('club', 'Đông người quá, nắm tay anh nha.', '사람 많아, 손 잡아.', '동 응어이 꽈, 남 따이 안 냐.', 'quá'),
    C('club', 'Anh thấy em nổi bật nhất ở đây.', '여기서 네가 제일 눈에 띄어.', '안 터이 엠 노이 벗 녓 어 더이.', '최상 nhất'),
    C('club', 'Nghỉ chút rồi quẩy tiếp nha.', '좀 쉬고 또 놀자.', '응이 쭛 조이 꿔이 띠엡 냐.', 'rồi'),
    C('club', 'Em cười lên, anh chụp nè!', '웃어, 찍는다!', '엠 끄어이 렌, 안 쭙 네!', 'nè'),
    C('club', 'Nhạc chậm rồi, nhảy gần chút nha.', '느린 곡이야, 가까이서 춰.', '냑 쩜 조이, 냐이 건 쭛 냐.', 'gần'),
    C('club', 'Anh vui khủng khiếp luôn!', '완전 신난다!', '안 부이 쿵 키엡 루온!', 'luôn'),
    C('club', 'Em có khát không, anh mua nước.', '목말라? 물 사올게.', '엠 꼬 캇 콩, 안 무어 느억.', 'có…không'),
    C('club', 'Đừng buông tay anh giữa đám đông.', '사람들 속에서 손 놓지 마.', '등 부옹 따이 안 즈어 담 동.', 'đừng'),
    C('club', 'Mình quay video quẩy nha!', '노는 거 영상 찍자!', '민 꽈이 비디오 꿔이 냐!', 'nha'),
    C('club', 'Anh thấy tối nay tuyệt vời ghê.', '오늘 밤 진짜 좋다.', '안 터이 또이 나이 뚜옛 버이 게.', 'ghê'),
    C('club', 'Sắp đóng cửa rồi, quẩy bài cuối nha.', '곧 닫아, 마지막 곡 놀자.', '삽 동 끄어 조이, 꿔이 바이 꾸오이 냐.', 'sắp·rồi'),
    C('club', 'Em mệt thì mình về nha.', '힘들면 가자.', '엠 멧 티 민 베 냐.', 'thì'),
    C('club', 'Số em bao nhiêu, anh nhắn sau.', '번호 뭐야? 나중에 문자할게.', '소 엠 바오 니에우, 안 냔 사우?', 'bao nhiêu'),

    # ── 칭찬·리액션 (praise) 40 ──
    C('praise', 'Em xinh thật đó.', '너 진짜 예뻐.', '엠 신 텃 도.', 'thật·đó'),
    C('praise', 'Nụ cười em dễ thương ghê.', '미소 귀엽다.', '누 끄어이 엠 제 트엉 게.', 'ghê'),
    C('praise', 'Anh mê giọng em luôn.', '목소리에 반했어.', '안 메 종 엠 루온.', 'luôn'),
    C('praise', 'Em mặc đồ hợp ghê.', '옷 잘 어울려.', '엠 막 도 헙 게.', 'ghê'),
    C('praise', 'Da em đẹp thật.', '피부 좋다.', '다 엠 데쁘 텃.', 'thật'),
    C('praise', 'Em nói chuyện có duyên ghê.', '말이 매력 있다.', '엠 노이 쭈옌 꼬 주옌 게.', 'ghê'),
    C('praise', 'Anh thích tính em.', '성격이 좋아.', '안 틱 띤 엠.', 'thích'),
    C('praise', 'Em làm anh cười hoài.', '자꾸 웃게 해.', '엠 람 안 끄어이 호아이.', '지속 hoài'),
    C('praise', 'Trời, em đáng yêu quá.', '와, 너무 사랑스러워.', '쩌이, 엠 당 이에우 꽈.', 'quá'),
    C('praise', 'Em thông minh nữa chứ.', '게다가 똑똑하잖아.', '엠 통 민 느어 쯔.', '당연 chứ'),
    C('praise', 'Anh chưa gặp ai như em.', '너 같은 사람 처음이야.', '안 쯔어 갑 아이 니으 엠.', 'chưa'),
    C('praise', 'Em hợp gu anh ghê.', '내 취향이야.', '엠 헙 구 안 게.', 'ghê'),
    C('praise', 'Nhìn em anh quên hết mệt.', '너 보니 피곤이 사라져.', '닌 엠 안 꿴 헷 멧.', 'hết'),
    C('praise', 'Em càng nhìn càng xinh.', '볼수록 예뻐.', '엠 깡 닌 깡 신.', 'càng…càng'),
    C('praise', 'Anh khen thật lòng đó.', '진심으로 하는 칭찬이야.', '안 켄 텃 롱 도.', 'đó'),
    C('praise', 'Em dễ thương nhất anh từng gặp.', '만난 사람 중 제일 귀여워.', '엠 제 트엉 녓 안 뜽 갑.', '최상 nhất'),
    C('praise', 'Sao em duyên vậy trời.', '왜 이렇게 매력적이야.', '사오 엠 주옌 버이 쩌이.', 'sao'),
    C('praise', 'Em cười là anh vui rồi.', '네가 웃으면 난 행복해.', '엠 끄어이 라 안 부이 조이.', 'là'),
    C('praise', 'Anh thích mắt em ghê.', '네 눈이 좋아.', '안 틱 맛 엠 게.', 'ghê'),
    C('praise', 'Em thơm ghê à.', '향기 좋다.', '엠 텀 게 아.', 'à'),
    C('praise', 'Anh nói thiệt chứ không xạo.', '진심이야, 거짓말 아냐.', '안 노이 티엣 쯔 콩 사오.', 'chứ'),
    C('praise', 'Em vừa xinh vừa hiền.', '예쁘고 착해.', '엠 브어 신 브어 히엔.', 'vừa…vừa'),
    C('praise', 'Nhìn em vui là anh vui.', '네가 즐거우면 나도 즐거워.', '닌 엠 부이 라 안 부이.', 'là'),
    C('praise', 'Em có nét riêng ghê.', '너만의 매력이 있어.', '엠 꼬 넷 지엥 게.', 'ghê'),
    C('praise', 'Anh bị em cuốn mất rồi.', '너한테 빠졌어.', '안 비 엠 꾸온 멋 조이.', 'rồi'),
    C('praise', 'Em làm anh tim đập nhanh.', '심장 빨리 뛰게 해.', '엠 람 안 띰 답 냐인.', '사역 làm'),
    C('praise', 'Trông em rạng rỡ ghê.', '환하게 빛나.', '쫑 엠 장 저 게.', 'ghê'),
    C('praise', 'Em nói tiếng Hàn giỏi quá.', '한국어 잘한다.', '엠 노이 띠엥 한 조이 꽈.', 'quá'),
    C('praise', 'Anh phục em thật đó.', '진짜 대단해.', '안 푹 엠 텃 도.', 'thật'),
    C('praise', 'Ai dạy em duyên vậy?', '누가 이렇게 매력 가르쳤어?', '아이 자이 엠 주옌 버이?', '의문 ai'),
    C('praise', 'Em càng cười càng xinh.', '웃을수록 예뻐.', '엠 깡 끄어이 깡 신.', 'càng…càng'),
    C('praise', 'Anh thích ở bên em.', '네 곁에 있는 게 좋아.', '안 틱 어 벤 엠.', 'ở'),
    C('praise', 'Em dịu dàng ghê ha.', '다정하다.', '엠 지우 장 게 하.', 'ha'),
    C('praise', 'Nói chuyện với em vui thật.', '너랑 얘기하니 즐거워.', '노이 쭈옌 버이 엠 부이 텃.', 'thật'),
    C('praise', 'Em làm anh muốn gặp hoài.', '자꾸 보고 싶게 해.', '엠 람 안 무온 갑 호아이.', 'hoài'),
    C('praise', 'Anh chưa từng khen ai vậy đâu.', '이렇게 칭찬한 적 없어.', '안 쯔어 뜽 켄 아이 버이 더우.', 'chưa từng'),
    C('praise', 'Em xứng đáng được cưng.', '너 사랑받을 만해.', '엠 씅 당 득 끙.', 'được'),
    C('praise', 'Nhìn em anh thấy dễ chịu.', '너 보면 편해.', '닌 엠 안 터이 제 찌우.', 'thấy'),
    C('praise', 'Em là kiểu người anh thích.', '내 이상형이야.', '엠 라 키우 응어이 안 틱.', 'là'),
    C('praise', 'Được quen em anh may mắn ghê.', '널 알게 돼서 운이 좋아.', '득 꾸언 엠 안 마이 만 게.', 'được'),

    # ── 번호·데이트·작별 (date) 40 ──
    C('date', 'Cho anh xin số em nha.', '번호 알려줘.', '쩌 안 신 소 엠 냐.', 'cho'),
    C('date', 'Em cho anh Facebook được không?', '페북 알려줄 수 있어?', '엠 쩌 안 페이스북 득 콩?', 'được không'),
    C('date', 'Anh nhắn em liền nha.', '바로 문자할게.', '안 냔 엠 리엔 냐.', 'liền'),
    C('date', 'Mai mình cà phê nha?', '내일 커피할까?', '마이 민 까 페 냐?', 'nha'),
    C('date', 'Tối mai em rảnh không?', '내일 저녁 시간 돼?', '또이 마이 엠 라인 콩?', 'không'),
    C('date', 'Anh muốn gặp em nữa.', '또 보고 싶어.', '안 무온 갑 엠 느어.', 'nữa'),
    C('date', 'Mình đi ăn tối được không?', '저녁 먹을까?', '민 디 안 또이 득 콩?', 'được không'),
    C('date', 'Anh đón em lúc mấy giờ?', '몇 시에 데리러 갈까?', '안 던 엠 룩 머이 저?', 'mấy giờ'),
    C('date', 'Cuối tuần đi biển với anh nha.', '주말에 바다 가자.', '꾸오이 뚜언 디 비엔 버이 안 냐.', 'với'),
    C('date', 'Em thích đi đâu, anh chiều.', '어디 가고 싶어? 맞춰줄게.', '엠 틱 디 더우, 안 찌에우.', '의문 đâu'),
    C('date', 'Anh nhớ em rồi đó.', '벌써 보고 싶어.', '안 녀 엠 조이 도.', 'rồi·đó'),
    C('date', 'Về nhà nhắn anh một tiếng nha.', '집 가면 문자 한 번 해.', '베 냐 냔 안 못 띠엥 냐.', 'một'),
    C('date', 'Anh đưa em về cho an toàn.', '안전하게 데려다줄게.', '안 드어 엠 베 쩌 안 또안.', 'cho'),
    C('date', 'Hôm nay vui ghê, cảm ơn em.', '오늘 즐거웠어, 고마워.', '홈 나이 부이 게, 깜 언 엠.', 'ghê'),
    C('date', 'Lần sau anh mời em ăn nha.', '다음엔 밥 살게.', '런 사우 안 머이 엠 안 냐.', 'lần sau'),
    C('date', 'Em ngủ ngon nha.', '잘 자.', '엠 응우 응온 냐.', 'nha'),
    C('date', 'Mai anh gọi em nha?', '내일 전화할게.', '마이 안 고이 엠 냐?', 'nha'),
    C('date', 'Anh chờ tin em đó.', '연락 기다릴게.', '안 쩌 띤 엠 도.', 'đó'),
    C('date', 'Mình hẹn hò thử nha?', '우리 사귀어볼까?', '민 헨 호 트 냐?', '시도 thử'),
    C('date', 'Em cho anh cơ hội nha.', '기회 좀 줘.', '엠 쩌 안 꺼 호이 냐.', 'cho'),
    C('date', 'Anh thích em thật lòng.', '진심으로 좋아해.', '안 틱 엠 텃 롱.', 'thật'),
    C('date', 'Về tới nơi nhắn anh nha.', '도착하면 문자해.', '베 떠이 너이 냔 안 냐.', 'nha'),
    C('date', 'Anh không muốn tối nay kết thúc.', '오늘 밤 끝나기 싫어.', '안 콩 무온 또이 나이 껫 툭.', '부정 không'),
    C('date', 'Mình gặp lại sớm nha.', '곧 또 보자.', '민 갑 라이 섬 냐.', 'gặp lại'),
    C('date', 'Em là người anh muốn tìm hiểu.', '알아가고 싶은 사람이야.', '엠 라 응어이 안 무온 띰 히에우.', 'là'),
    C('date', 'Cho anh số rồi anh đặt bàn.', '번호 주면 예약할게.', '쩌 안 소 조이 안 닷 반.', 'rồi'),
    C('date', 'Tuần sau mình đi xem phim nha.', '다음 주에 영화 보자.', '뚜언 사우 민 디 셈 핌 냐.', 'nha'),
    C('date', 'Anh rảnh cả cuối tuần đó.', '주말 내내 한가해.', '안 라인 까 꾸오이 뚜언 도.', 'đó'),
    C('date', 'Em thích quán nào thì nói anh.', '좋아하는 데 있으면 말해.', '엠 틱 꽌 나오 티 노이 안.', 'thì'),
    C('date', 'Gặp em lần nữa anh vui lắm.', '또 만나면 정말 좋겠어.', '갑 엠 런 느어 안 부이 람.', 'lắm'),
    C('date', 'Anh giữ liên lạc với em nha.', '계속 연락하자.', '안 즈 리엔 락 버이 엠 냐.', 'với'),
    C('date', 'Đừng để anh chờ lâu nha.', '오래 기다리게 하지 마.', '등 데 안 쩌 러우 냐.', 'đừng'),
    C('date', 'Em nhắn anh khi nào rảnh nha.', '시간 될 때 문자해.', '엠 냔 안 키 나오 라인 냐.', 'nha'),
    C('date', 'Anh muốn biết thêm về em.', '너에 대해 더 알고 싶어.', '안 무온 비엣 템 베 엠.', 'thêm'),
    C('date', 'Chúc em về nhà bình an.', '집까지 잘 가.', '쭉 엠 베 냐 빈 안.', 'chúc'),
    C('date', 'Mai nhớ dậy sớm, đừng thức khuya nha.', '내일 일찍 일어나, 밤새지 마.', '마이 녀 저이 섬, 등 특 쿠야 냐.', 'đừng'),
    C('date', 'Anh sẽ nhắn em mỗi ngày.', '매일 문자할게.', '안 세 냔 엠 모이 응아이.', '미래 sẽ'),
    C('date', 'Em cười lần nữa cho anh xem đi.', '한 번 더 웃어봐.', '엠 끄어이 런 느어 쩌 안 셈 디.', 'đi'),
    C('date', 'Hẹn em ngày mai, ngủ ngon nha.', '내일 봐, 잘 자.', '헨 엠 응아이 마이, 응우 응온 냐.', 'nha'),
    C('date', 'Gặp được em là điều tuyệt nhất tối nay.', '널 만난 게 오늘 밤 최고야.', '갑 득 엠 라 디에우 뚜옛 녓 또이 나이.', 'nhất'),
]


def main():
    from collections import Counter
    from viet_read_south import fix_read
    skip = 0
    for c in CARDS:
        c['read'], ok = fix_read(c['vi'], c['read'])
        if not ok:
            skip += 1
            print(f'  [정렬X] {c["vi"]} | {c["read"]}')
    cnt = Counter(c['cat'] for c in CARDS)
    # 중복 vi 검사
    vis = [c['vi'] for c in CARDS]
    dup = [v for v, n in Counter(vis).items() if n > 1]
    if dup:
        raise SystemExit(f'중복 문장: {dup}')
    data = {
        '_note': ('카페·펍·클럽 회화 플래시카드 200문장(대화문 아님). 5카테고리×40. '
                  'vi/ko/read(독음)/cat/focus. 남부 구어, 음성=남부 여성 vbee. ⚠️ 원어민 감수 전제.'),
        'cats': [{'key': k, 'label': l, 'emoji': e} for k, l, e in CATS],
        'cards': CARDS,
    }
    OUT.write_text(json.dumps(data, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print(f'총 {len(CARDS)}문장 · 카테고리별 {dict(cnt)} · 독음 남부화(정렬실패 {skip})')


if __name__ == '__main__':
    main()
