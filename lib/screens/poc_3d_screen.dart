import 'package:flutter/material.dart';
import 'package:flutter_3d_controller/flutter_3d_controller.dart';

import '../widgets/dream_sky.dart';

/// 캐릭터 3D 검증용 PoC 화면 (임시).
/// 목적: Flutter에서 실시간 .glb 렌더가 (1)되는지 (2)성능 (3)배경 투과(톤) (4)애니메이션 을 확인.
/// webview 기반 flutter_3d_controller(model-viewer) 사용. 검증 끝나면 통째 삭제 예정.
class Poc3dScreen extends StatefulWidget {
  const Poc3dScreen({super.key});

  @override
  State<Poc3dScreen> createState() => _Poc3dScreenState();
}

class _Poc3dScreenState extends State<Poc3dScreen> {
  final Flutter3DController _controller = Flutter3DController();

  // 검증용 공개 샘플 모델들.
  static const Map<String, String> _models = {
    'Astronaut (정적)':
        'https://modelviewer.dev/shared-assets/models/Astronaut.glb',
    'Robot (애니)':
        'https://modelviewer.dev/shared-assets/models/RobotExpressive/RobotExpressive.glb',
    'Horse (애니)':
        'https://modelviewer.dev/shared-assets/models/Horse.glb',
  };

  late String _current = _models.values.first;
  String _status = '로딩 대기';
  List<String> _animations = const [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.18),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('3D PoC — 검증용'),
      ),
      body: SizedBox.expand(
        child: DreamSky(
          child: SafeArea(
            child: Column(
              children: [
                // 모델 선택
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: _models.entries.map((e) {
                      final active = e.value == _current;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(e.key),
                          selected: active,
                          onSelected: (_) => setState(() {
                            _current = e.value;
                            _status = '로딩 중…';
                            _animations = const [];
                          }),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                // 3D 뷰어 (배경 투과되면 DreamSky 하늘이 비쳐 보여야 함 = 톤 확인)
                Expanded(
                  child: Flutter3DViewer(
                    key: ValueKey(_current),
                    src: _current,
                    controller: _controller,
                    progressBarColor: const Color(0xFFC58FD6),
                    enableTouch: true,
                    onProgress: (p) {},
                    onLoad: (modelAddress) async {
                      final anims = await _controller.getAvailableAnimations();
                      if (!mounted) return;
                      setState(() {
                        _status = '로드 완료 · 애니 ${anims.length}개';
                        _animations = anims;
                      });
                    },
                    onError: (error) {
                      if (!mounted) return;
                      setState(() => _status = '에러: $error');
                    },
                  ),
                ),
                // 상태 + 컨트롤
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  color: Colors.black.withValues(alpha: 0.22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_status,
                          style: const TextStyle(color: Colors.white, fontSize: 13)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _btn('회전', () => _controller.setCameraOrbit(20, 70, 4)),
                          _btn('리셋', () => _controller.resetCameraOrbit()),
                          if (_animations.isNotEmpty)
                            _btn('애니 재생',
                                () => _controller.playAnimation(animationName: _animations.first)),
                          if (_animations.isNotEmpty)
                            _btn('애니 정지', () => _controller.stopAnimation()),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _btn(String label, VoidCallback onTap) => FilledButton.tonal(
        onPressed: onTap,
        style: FilledButton.styleFrom(
            visualDensity: VisualDensity.compact),
        child: Text(label),
      );
}
