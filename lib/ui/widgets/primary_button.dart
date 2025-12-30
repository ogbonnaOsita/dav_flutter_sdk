import 'package:dav_flutter_sdk/constant/configurations/theme_extension.dart';
import 'package:dav_flutter_sdk/ui/widgets/line_spin_fade_loader.dart';
import 'package:flutter/material.dart';

typedef AsyncOrVoidCallback = Function()?;

class PrimaryButton extends StatefulWidget {
  final AsyncOrVoidCallback onPressed;
  final String text;
  final bool isLoading;
  final Widget? customChild;

  const PrimaryButton({
    super.key,
    required this.onPressed,
    required this.text,
    this.isLoading = false,
    this.customChild,
  });

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _isLoading = false;

  @override
  void didUpdateWidget(PrimaryButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isLoading != widget.isLoading) {
      setState(() => _isLoading = widget.isLoading);
    }
  }

  @override
  Widget build(BuildContext context) {
    final btnBackground = context.pluginTheme.solidBtnBackground!;

    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: (widget.onPressed == null || _isLoading)
            ? null
            : () async {
                if (_isLoading) return;

                setState(() => _isLoading = true);
                try {
                  final callback = widget.onPressed;
                  if (callback != null) {
                    await callback();
                  }
                } catch (error) {
                  debugPrint("Error in button action: $error");
                } finally {
                  if (mounted) {
                    setState(() => _isLoading = false);
                  }
                }
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: btnBackground,
          foregroundColor: context.pluginTheme.solidBtnForeground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          disabledBackgroundColor:
              Theme.of(context).brightness == Brightness.light
                  ? Colors.grey[350]
                  : Colors.grey[700],
          disabledForegroundColor:
              Theme.of(context).brightness == Brightness.light
                  ? Colors.grey[600]
                  : Colors.grey[550],
        ),
        child: _isLoading
            ? LineSpinFadeLoader(
                color: context.pluginTheme.solidBtnForeground!,
                size: 24,
              )
            : widget.customChild ??
                Text(
                  widget.text,
                  style: TextStyle(
                    color: context.getTextColor(),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
      ),
    );
  }
}
