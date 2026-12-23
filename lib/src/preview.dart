import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:material_ui/material_ui.dart';

/// Window metrics of a device. The Duo numbers are simulator measurements
/// published by third parties (iOS 27.1), not figures from Apple.
class PreviewDevice {
  const PreviewDevice(
    this.name,
    this.size,
    this.padding, {
    this.features = const [],
  });

  final String name;
  final Size size;
  final EdgeInsets padding;
  final List<DisplayFeature> features;
}

const previewDevices = [
  PreviewDevice(
    'Duo closed',
    Size(466, 678),
    EdgeInsets.only(right: 84, bottom: 34),
  ),
  PreviewDevice(
    'Duo open',
    Size(951, 669),
    EdgeInsets.only(right: 84, bottom: 34),
  ),
  PreviewDevice(
    'Duo half-open',
    Size(951, 669),
    EdgeInsets.only(right: 84, bottom: 34),
    features: [
      DisplayFeature(
        bounds: Rect.fromLTRB(455.5, 0, 495.5, 669),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      ),
    ],
  ),
  PreviewDevice(
    'Duo open, upright',
    Size(669, 951),
    EdgeInsets.only(top: 82, bottom: 34),
  ),
  PreviewDevice(
    'iPhone 17',
    Size(402, 874),
    EdgeInsets.only(top: 62, bottom: 34),
  ),
  PreviewDevice(
    'iPhone 17, side',
    Size(874, 402),
    EdgeInsets.only(left: 62, right: 62, bottom: 20),
  ),
];

/// Runs [child] in a window of the chosen size. The child keeps its state when
/// the device changes, just as it does when a real Duo is opened.
class PreviewFrame extends StatefulWidget {
  const PreviewFrame({super.key, required this.child});

  final Widget child;

  @override
  State<PreviewFrame> createState() => _PreviewFrameState();
}

class _PreviewFrameState extends State<PreviewFrame> {
  var _device = previewDevices.first;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF3A3C42),
    child: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final d in previewDevices)
                  ChoiceChip(
                    label: Text(d.name),
                    selected: d == _device,
                    onSelected: (_) => setState(() => _device = d),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: FittedBox(
                child: Container(
                  width: _device.size.width + 12,
                  height: _device.size.height + 12,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(38),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(32),
                    child: MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        size: _device.size,
                        padding: _device.padding,
                        viewPadding: _device.padding,
                        viewInsets: EdgeInsets.zero,
                        displayFeatures: _device.features,
                      ),
                      child: widget.child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
