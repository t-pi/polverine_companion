import 'package:material_ui/material_ui.dart';

import 'package:url_launcher/url_launcher.dart';

class Hyperlink extends StatelessWidget {
  final String _url;
  final String _text;

  /// returns a clickable Text widget with link to _url and _text as content
  Hyperlink(this._url, this._text);

  Future<void> _launchUrl(BuildContext context) async {
    final launched = await launchUrl(
      Uri.parse(_url),
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not open $_url')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      child: Text(
        _text,
        style: TextStyle(decoration: TextDecoration.underline),
      ),
      onTap: () => _launchUrl(context),
    );
  }
}
