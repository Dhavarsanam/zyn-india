import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import 'common.dart';

/// Pick a model / variant from a list, or switch to typing it by hand.
///
/// Shows a picker when [options] is non-empty, with an "Other (type it)"
/// entry at the end. Choosing that — or having a value that isn't in the
/// list, e.g. an older ad — switches to a text box, which has a button to go
/// back to the list. With no options it is just a text box.
class CatalogField extends StatefulWidget {
  const CatalogField({
    super.key,
    required this.controller,
    required this.options,
    required this.pickHint,
    required this.typeHint,
    required this.sheetTitle,
    this.label,
    this.required = false,
    this.showError = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final List<String> options;

  /// "Select model" (picker) and "e.g. Swift, Creta" (text box).
  final String pickHint;
  final String typeHint;
  final String sheetTitle;

  /// Floating label, for forms that use labels instead of headings.
  final String? label;
  final bool required;

  /// Mark the picker red when it is required and still empty.
  final bool showError;

  /// Called after the value changes (so dependent fields can reset).
  final VoidCallback? onChanged;

  static const other = 'Other (type it)';

  @override
  State<CatalogField> createState() => _CatalogFieldState();
}

class _CatalogFieldState extends State<CatalogField> {
  late bool _typing = _startTyping();

  bool _startTyping() {
    final v = widget.controller.text.trim();
    return widget.options.isEmpty ||
        (v.isNotEmpty && !widget.options.contains(v));
  }

  @override
  void didUpdateWidget(CatalogField old) {
    super.didUpdateWidget(old);
    // A new brand / model brings a new list: start from the list again.
    if (old.options.join('|') != widget.options.join('|')) {
      _typing = _startTyping();
    }
  }

  Future<void> _pick() async {
    final r = await pickOption(context, widget.sheetTitle, [
      ...widget.options,
      CatalogField.other,
    ]);
    if (r == null || !mounted) return;
    setState(() {
      if (r == CatalogField.other) {
        _typing = true;
        widget.controller.clear();
      } else {
        widget.controller.text = r;
      }
    });
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (!_typing) {
      final v = widget.controller.text.trim();
      return PickerField(
        label: widget.label,
        value: v.isEmpty ? null : v,
        hint: tr(widget.pickHint),
        error: widget.showError && widget.required && v.isEmpty,
        onTap: _pick,
      );
    }
    return TextFormField(
      controller: widget.controller,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.typeHint,
        suffixIcon: widget.options.isEmpty
            ? null
            : IconButton(
                tooltip: tr('Choose from list'),
                icon: const Icon(Icons.list),
                onPressed: () {
                  setState(() => _typing = false);
                  if (!widget.options.contains(widget.controller.text)) {
                    widget.controller.clear();
                  }
                  _pick();
                },
              ),
      ),
      onChanged: (_) => widget.onChanged?.call(),
      validator: widget.required
          ? (v) =>
                (v ?? '').trim().isEmpty ? tr('This field is mandatory') : null
          : null,
    );
  }
}
