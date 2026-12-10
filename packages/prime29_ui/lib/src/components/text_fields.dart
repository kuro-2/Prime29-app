import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/icons/prime29_icons.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';

/// 56 h text field with floating label, helper/error below in `bodyS`.
/// Error = chili border + icon + message (DESIGN.md §7).
class Prime29TextField extends StatelessWidget {
  const new({
    required this.label,
    this.controller,
    this.helper,
    this.error,
    this.hint,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.prefix,
    this.suffix,
    this.obscureText = false,
    this.enabled = true,
    this.maxLines = 1,
    this.focusNode,
    this.textCapitalization = TextCapitalization.none,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final String? helper;
  final String? error;
  final String? hint;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? prefix;
  final Widget? suffix;
  final bool obscureText;
  final bool enabled;
  final int maxLines;
  final FocusNode? focusNode;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      obscureText: obscureText,
      maxLines: maxLines,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      autofillHints: autofillHints,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textCapitalization: textCapitalization,
      style: context.text.bodyL,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        helperMaxLines: 3,
        errorText: error,
        errorMaxLines: 3,
        prefixIcon: prefix,
        suffixIcon: error != null
            ? Icon(Prime29Icons.error, color: c.chili, size: 20)
            : suffix,
        constraints: maxLines == 1
            ? BoxConstraints(minHeight: context.space.inputHeight)
            : null,
      ),
    );
  }
}

/// US phone input with a fixed +1 prefix and "(555) 123-4567" mask.
class PhoneField extends StatelessWidget {
  const new({
    required this.controller,
    this.label = 'Phone number',
    this.error,
    this.helper,
    this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String? error;
  final String? helper;
  final ValueChanged<String>? onSubmitted;

  /// The 10 digits entered, or null if incomplete. E.164: `+1$digits`.
  static String? digitsOf(String text) {
    final digits = text.replaceAll(RegExp(r'\D'), '');
    return digits.length == 10 ? digits : null;
  }

  @override
  Widget build(BuildContext context) {
    return Prime29TextField(
      label: label,
      controller: controller,
      error: error,
      helper: helper,
      keyboardType: TextInputType.phone,
      autofillHints: const [AutofillHints.telephoneNumberNational],
      inputFormatters: [UsPhoneFormatter()],
      onSubmitted: onSubmitted,
      prefix: Padding(
        padding: EdgeInsets.only(
          left: context.space.s4,
          right: context.space.s2,
        ),
        child: Text(
          '+1',
          style: context.text.bodyL.copyWith(color: context.tokens.inkMuted),
        ),
      ),
    );
  }
}

/// Formats up to 10 digits as "(555) 123-4567".
class UsPhoneFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 11 && digits.startsWith('1')) {
      digits = digits.substring(1);
    }
    if (digits.length > 10) digits = digits.substring(0, 10);
    final b = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i == 0) b.write('(');
      if (i == 3) b.write(') ');
      if (i == 6) b.write('-');
      b.write(digits[i]);
    }
    final text = b.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Six-box one-time code input with SMS auto-fill.
class OtpField extends StatefulWidget {
  const new({
    required this.onCompleted,
    this.length = 6,
    this.error,
    super.key,
  });

  final ValueChanged<String> onCompleted;
  final int length;
  final String? error;

  @override
  State<OtpField> createState() => _OtpFieldState();
}

class _OtpFieldState extends State<OtpField> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final r = context.radius;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            // Invisible real field: handles keyboard, paste and auto-fill.
            Opacity(
              opacity: 0,
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                autofocus: true,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                maxLength: widget.length,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (v) {
                  setState(() {});
                  if (v.length == widget.length) widget.onCompleted(v);
                },
              ),
            ),
            GestureDetector(
              onTap: _focus.requestFocus,
              child: Semantics(
                label: 'Verification code, ${widget.length} digits',
                value: _controller.text,
                textField: true,
                child: Row(
                  children: [
                    for (var i = 0; i < widget.length; i++) ...[
                      if (i > 0) SizedBox(width: context.space.s2),
                      Expanded(
                        child: AnimatedContainer(
                          duration: context.motion.quick.duration,
                          height: context.space.inputHeight,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius: r.rS,
                            border: Border.all(
                              color: widget.error != null
                                  ? c.chili
                                  : i == _controller.text.length &&
                                        _focus.hasFocus
                                  ? c.ink
                                  : c.lineStrong,
                              width: i == _controller.text.length ? 2 : 1,
                            ),
                          ),
                          child: Text(
                            i < _controller.text.length
                                ? _controller.text[i]
                                : '',
                            style: context.text.titleL,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        if (widget.error != null) ...[
          SizedBox(height: context.space.s2),
          Text(
            widget.error!,
            style: context.text.bodyS.copyWith(color: c.chili),
          ),
        ],
      ],
    );
  }
}

/// Sunken search field: icon left, clear button right.
class SearchField extends StatefulWidget {
  const new({
    required this.hint,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    super.key,
  });

  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final border = OutlineInputBorder(
      borderRadius: context.radius.rS,
      borderSide: BorderSide.none,
    );
    return TextField(
      controller: _controller,
      autofocus: widget.autofocus,
      textInputAction: TextInputAction.search,
      onChanged: (v) {
        setState(() {});
        widget.onChanged?.call(v);
      },
      onSubmitted: widget.onSubmitted,
      style: context.text.bodyL,
      decoration: InputDecoration(
        hintText: widget.hint,
        filled: true,
        fillColor: c.surfaceSunken,
        prefixIcon: Icon(Prime29Icons.search, color: c.inkMuted, size: 20),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: Icon(Prime29Icons.clear, color: c.inkSubtle, size: 20),
                onPressed: () {
                  _controller.clear();
                  setState(() {});
                  widget.onChanged?.call('');
                },
              ),
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: context.radius.rS,
          borderSide: BorderSide(color: c.ink, width: 2),
        ),
      ),
    );
  }
}

/// One address suggestion shown under an [AddressField].
class AddressSuggestion {
  const new({
    required this.id,
    required this.primary,
    required this.secondary,
    this.isRecent = false,
  });

  final String id;
  final String primary;
  final String secondary;
  final bool isRecent;
}

/// Address input with recent addresses and autocomplete suggestions.
/// The Places lookup is injected via [suggest] so the UI package stays
/// backend-agnostic.
class AddressField extends StatefulWidget {
  const new({
    required this.suggest,
    required this.onSelected,
    this.recent = const [],
    this.label = 'Street address',
    super.key,
  });

  final Future<List<AddressSuggestion>> Function(String query) suggest;
  final ValueChanged<AddressSuggestion> onSelected;
  final List<AddressSuggestion> recent;
  final String label;

  @override
  State<AddressField> createState() => _AddressFieldState();
}

class _AddressFieldState extends State<AddressField> {
  final _controller = TextEditingController();
  List<AddressSuggestion> _results = const [];
  int _requestId = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onChanged(String query) async {
    final id = ++_requestId;
    if (query.trim().length < 3) {
      setState(() => _results = const []);
      return;
    }
    final results = await widget.suggest(query);
    if (!mounted || id != _requestId) return;
    setState(() => _results = results);
  }

  @override
  Widget build(BuildContext context) {
    final items = _controller.text.trim().length < 3 ? widget.recent : _results;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Prime29TextField(
          label: widget.label,
          controller: _controller,
          autofillHints: const [AutofillHints.fullStreetAddress],
          onChanged: _onChanged,
          prefix: Icon(Prime29Icons.location, color: context.tokens.inkMuted),
        ),
        for (final s in items)
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: context.space.s1),
            leading: Icon(
              s.isRecent ? Prime29Icons.clock : Prime29Icons.location,
              color: context.tokens.inkMuted,
            ),
            title: Text(s.primary, style: context.text.titleS),
            subtitle: Text(s.secondary, style: context.text.bodyS),
            onTap: () => widget.onSelected(s),
          ),
      ],
    );
  }
}
