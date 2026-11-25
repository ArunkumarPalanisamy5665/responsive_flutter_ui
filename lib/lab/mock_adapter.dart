import 'dart:async';

import 'package:magic_adaptive_ui/magic_adaptive_ui.dart';

/// A deterministic stand-in for a model, so the lab is testable with nothing
/// installed.
///
/// It is labelled as a mock everywhere it appears in the UI. It does not
/// pretend to understand the request: it matches a few keywords and returns
/// a tree built from those. The point is that every control in the lab does
/// the real thing -- generate, validate, repair, render, refine -- against a
/// real adapter interface, so the only untested link is the model itself.
class MockModelAdapter implements MagicModelAdapter {
  MockModelAdapter({this.latency = const Duration(milliseconds: 400)});

  final Duration latency;

  @override
  String get name => 'mock (offline)';

  @override
  bool get supportsVision => true;

  @override
  Future<MagicModelAvailability> probe() async => const MagicModelAvailability(
        reachable: true,
        modelPresent: true,
        models: <String>['mock'],
        detail: 'the built-in mock: no model is running, and no request '
            'leaves this machine',
      );

  @override
  Future<MagicModelResponse> complete(
    List<MagicModelMessage> messages, {
    MagicCancelToken? cancel,
  }) async {
    final started = DateTime.now();
    // Real latency, so cancellation and the spinner can actually be tested.
    final deadline = Future<void>.delayed(latency);
    if (cancel != null) {
      final raced = await Future.any<Object?>(<Future<Object?>>[
        deadline.then((_) => _done),
        cancel.whenCancelled.then((_) => _cancelled),
      ]);
      if (identical(raced, _cancelled)) throw MagicModelCancelled();
    } else {
      await deadline;
    }

    final last = messages.last;
    final prompt = last.text.toLowerCase();
    final hasImage = messages.any((m) => m.images.isNotEmpty);

    final String json;
    if (prompt.contains('corrected json')) {
      json = _dashboard('Corrected');
    } else if (prompt.contains('apply this change')) {
      json = _dashboard('Updated');
    } else if (hasImage) {
      json = _dashboard('From screenshot');
    } else if (prompt.contains('form') ||
        prompt.contains('sign up') ||
        prompt.contains('login')) {
      json = _form;
    } else if (prompt.contains('list') || prompt.contains('inbox')) {
      json = _list;
    } else {
      json = _dashboard('Overview');
    }

    return MagicModelResponse(
      text: json,
      model: 'mock',
      promptTokens: prompt.length ~/ 4,
      completionTokens: json.length ~/ 4,
      elapsed: DateTime.now().difference(started),
    );
  }

  static final Object _done = Object();
  static final Object _cancelled = Object();

  static String _dashboard(String title) => '''
{"type":"Column","properties":{"gap":16},"children":[
  {"type":"Text","properties":{"text":"$title","role":"headlineSmall"}},
  {"type":"Text","properties":{"text":"Mock output. No model was consulted.","role":"bodySmall"}},
  {"type":"Grid","properties":{"minItemWidth":180,"balanceRows":true},"children":[
    {"type":"Stat","properties":{"label":"Total revenue","value":"\\u0024{metrics/revenue}","delta":"+12.4%","deltaTone":"success","icon":"money"}},
    {"type":"Stat","properties":{"label":"Active users","value":"\\u0024{metrics/users}","delta":"+5.1%","deltaTone":"success","icon":"people"}},
    {"type":"Stat","properties":{"label":"Conversion","value":"\\u0024{metrics/conversion}","delta":"-0.3%","deltaTone":"danger","icon":"percent"}},
    {"type":"Stat","properties":{"label":"Avg. session","value":"\\u0024{metrics/session}","delta":"+48s","deltaTone":"success","icon":"clock"}}
  ]},
  {"type":"Panel","properties":{"title":"Recent activity","actionLabel":"View all","onAction":"viewAll"},"children":[
    {"type":"List","properties":{"divided":true},"children":[
      {"type":"Text","properties":{"text":"Workspace created"}},
      {"type":"Text","properties":{"text":"Report exported"}},
      {"type":"Text","properties":{"text":"Member invited"}}
    ]}
  ]}
]}''';

  static const String _form = '''
{"type":"Column","properties":{"gap":12},"children":[
  {"type":"Text","properties":{"text":"Create account","role":"headlineSmall"}},
  {"type":"TextField","id":"email","properties":{"label":"Email","value":"\\u0024{form/email}","onChanged":"email"}},
  {"type":"TextField","id":"password","properties":{"label":"Password","obscure":true,"value":"\\u0024{form/password}","onChanged":"password"}},
  {"type":"CheckBox","id":"terms","properties":{"label":"I accept the terms","value":"\\u0024{form/terms}","onChanged":"terms"}},
  {"type":"Button","id":"submit","properties":{"label":"Sign up","onPressed":"submit"}}
]}''';

  static const String _list = '''
{"type":"Column","properties":{"gap":12},"children":[
  {"type":"Text","properties":{"text":"Inbox","role":"headlineSmall"}},
  {"type":"Panel","children":[
    {"type":"List","properties":{"divided":true},"children":[
      {"type":"Text","properties":{"text":"Northwind import"}},
      {"type":"Text","properties":{"text":"Weekly digest"}},
      {"type":"Text","properties":{"text":"Quarterly review"}}
    ]}
  ]}
]}''';
}
