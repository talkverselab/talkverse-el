#!/usr/bin/env python3
"""남부 문장 → 북부 말(낱말·어미·호칭 바꿈). 북부판은 남부 확정본에서 이 표로 바꾼 뒤 손으로 본다(사용자 2026-12-03).
  from north_words_vi import north"""
import re

B = r'(?<![\wÀ-ỹ])'; E_ = r'(?![\wÀ-ỹ])'
SUB = [('dạ hông sao', 'không sao'), ('nắng biển dữ lắm', 'nắng biển gắt lắm'), ('nắng ngoài này dữ lắm', 'nắng ngoài này gắt lắm'), ('dữ lắm', 'lắm'), ('dữ thế', 'thế'), ('dữ vậy', 'thế'),
       ('hồi đó', 'hồi ấy'), ('hồi nào', 'lúc nào'), ('hồi sáng nè', 'sáng nay đấy'), ('hồi sáng', 'lúc sáng'), ('hồi nhỏ', 'hồi bé'), ('thằng nhỏ', 'thằng bé'), ('con nít', 'trẻ con'),
       ('hột vịt lộn', 'trứng vịt lộn'), ('nhà ba em, ba đang', 'nhà bố em, bố đang'), ('quá ha', 'quá nhỉ'), ('hoài', 'mãi'), ('hẻm', 'ngõ'), ('tô', 'bát'), ('dùm', 'giúp'), ('té', 'ngã'), ('ghe', 'thuyền'),
       ('hình như', 'hình như'), ('tiếp tân', 'lễ tân'), ('gửi lộn', 'gửi nhầm'), ('lộn', 'nhầm'), ('tấm hình', 'tấm ảnh'), ('chụp hình', 'chụp ảnh'), ('hình đó', 'ảnh đấy'), ('gọi kiếm', 'gọi tìm'), ('ổ bánh mì', 'cái bánh mì'), ('kế bên', 'bên cạnh'), ('y chang', 'y hệt'), ('làm mai', 'làm mối'), ('chút xíu', 'một tí'), ('hồi nãy', 'lúc nãy'), ('bữa nay', 'hôm nay'), ('hổm rày', 'dạo này'), ('hết trơn', 'hết sạch'),
       ('mắc cỡ', 'xấu hổ'), ('mắc cười', 'buồn cười'), ('quá trời', 'lắm'), ('thấy ghê', 'kinh thế'), ('tụi mình', 'bọn mình'), ('tụi', 'bọn'),
       ('xe hơi', 'ô tô'), ('kẹt xe', 'tắc đường'), ('xe đò', 'xe khách'), ('đậu hũ', 'đậu phụ'), ('chả giò', 'nem rán'), ('bi nhiêu', 'bao nhiêu'), ('đậu xe', 'đỗ xe'),
       ('hổng', 'không'), ('hông', 'không'), ('hong', 'không'), ('nghen', 'nhé'), ('nha', 'nhé'), ('hen', 'nhỉ'), ('vầy', 'thế này'), ('vậy', 'thế'),
       ('thiệt', 'thật'), ('mắc', 'đắt'), ('nè', 'này'), ('hả', 'à'), ('ổng', 'ông ấy'), ('bả', 'bà ấy'), ('ẻm', 'em ấy'), ('tui', 'tôi'), ('mầy', 'mày'),
       ('coi', 'xem'), ('kêu', 'gọi'), ('ly', 'cốc'), ('bự', 'to'), ('xài', 'dùng'), ('lẹ', 'nhanh'), ('trễ', 'muộn'), ('má', 'mẹ'), ('quẹo', 'rẽ'),
       ('vô', 'vào'), ('chớ', 'chứ'), ('heo', 'lợn'), ('bông', 'hoa'), ('nón', 'mũ'), ('muỗng', 'thìa'), ('hên', 'may'), ('dơ', 'bẩn'), ('mập', 'béo'),
       ('đó', 'đấy'), ('ủa', 'ơ'), ('tới', 'đến'), ('giùm', 'giúp'), ('xíu', 'tí'), ('bịnh', 'bệnh'), ('nhứt', 'nhất'), ('lầu', 'tầng'), ('ngàn', 'nghìn'),
       ('xạo', 'điêu'), ('bắp', 'ngô'), ('lận', 'cơ'), ('bao lì xì', 'phong bao lì xì'), ('chén', 'bát'), ('dĩa', 'đĩa'), ('ba mẹ', 'bố mẹ'), ('ba má', 'bố mẹ')]
def north(s):
    s = re.sub(r'[Dd]ạ hông(?=[,.!?])', 'Không ạ', s)
    s = re.sub(r'([Dd])ạ hông' + E_, r'\1ạ không', s)
    s = re.sub(r'(?<!rẽ )(?<!bên )(?<!tay )(?<!phía )(?<!quẹo )(?<!Quẹo )(?<!Rẽ )(?<!Bên )' + B + 'trái' + E_, 'quả', s)
    s = re.sub(r' á(?=[ ,.!])', ' ấy', s)
    for a, b in SUB:
        s = re.sub(B + re.escape(a) + E_, lambda m: (b[0].upper() + b[1:]) if m.group(0)[0].isupper() else b, s, flags=re.I)
    return s
