import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Pins [header] and lets [body] scroll underneath it.
///
/// The header is painted after the body, so content that moves up, including
/// card shadows, passes behind the bar instead of covering it. [header] should
/// fill its width with an opaque color.
class ScrollsBehindHeader extends StatelessWidget {
  const ScrollsBehindHeader({
    super.key,
    required this.header,
    required this.body,
  });

  final Widget header;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return CustomMultiChildLayout(
      delegate: _ScrollsBehindHeaderDelegate(),
      children: <Widget>[
        LayoutId(
          id: _BehindHeaderSlot.body,
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            sortKey: const OrdinalSortKey(1.0),
            child: body,
          ),
        ),
        LayoutId(
          id: _BehindHeaderSlot.header,
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            sortKey: const OrdinalSortKey(0.0),
            child: header,
          ),
        ),
      ],
    );
  }
}

enum _BehindHeaderSlot { header, body }

class _ScrollsBehindHeaderDelegate extends MultiChildLayoutDelegate {
  _ScrollsBehindHeaderDelegate();

  @override
  void performLayout(Size size) {
    final Size headerSize = layoutChild(
      _BehindHeaderSlot.header,
      BoxConstraints(maxWidth: size.width),
    );
    final double bodyHeight = size.height - headerSize.height;
    layoutChild(
      _BehindHeaderSlot.body,
      BoxConstraints.tightFor(
        width: size.width,
        height: bodyHeight < 0 ? 0 : bodyHeight,
      ),
    );
    positionChild(_BehindHeaderSlot.header, Offset.zero);
    positionChild(_BehindHeaderSlot.body, Offset(0, headerSize.height));
  }

  @override
  bool shouldRelayout(_ScrollsBehindHeaderDelegate oldDelegate) => false;
}
