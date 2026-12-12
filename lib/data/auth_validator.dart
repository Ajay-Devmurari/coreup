import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class AuthValidator {
  AuthValidator._();

  static final RegExp _localRe = RegExp(r'^[a-zA-Z0-9._%+\-]+$');
  static final RegExp _labelRe = RegExp(r'^[a-zA-Z0-9-]+$');
  static final RegExp _tldRe = RegExp(r'^[a-zA-Z]{2,24}$');
  static final RegExp _nameAllowed = RegExp(r"^[a-zA-Z\s.'\-]+$");
  static final RegExp _hasLetter = RegExp(r'[a-zA-Z]');
  static final RegExp _hasDigit = RegExp(r'\d');

  static const Map<String, String> _typoDomains = {
    'gl.com': 'gmail.com',
    'gmai.com': 'gmail.com',
    'gmal.com': 'gmail.com',
    'gamil.com': 'gmail.com',
    'gmial.com': 'gmail.com',
    'gmali.com': 'gmail.com',
    'gmil.com': 'gmail.com',
    'gnail.com': 'gmail.com',
    'gmaill.com': 'gmail.com',
    'gmail.co': 'gmail.com',
    'gmail.cm': 'gmail.com',
    'gmail.con': 'gmail.com',
    'gmail.om': 'gmail.com',
    'gmail.cim': 'gmail.com',
    'gmail.vom': 'gmail.com',
    'gmail.xom': 'gmail.com',
    'gmail.in': 'gmail.com',
    'yaho.com': 'yahoo.com',
    'yhoo.com': 'yahoo.com',
    'yahooo.com': 'yahoo.com',
    'yahoo.co': 'yahoo.com',
    'yahoo.cm': 'yahoo.com',
    'yahoo.con': 'yahoo.com',
    'outlok.com': 'outlook.com',
    'outllok.com': 'outlook.com',
    'outloo.com': 'outlook.com',
    'outlook.cm': 'outlook.com',
    'outlook.con': 'outlook.com',
    'hotmal.com': 'hotmail.com',
    'hotmai.com': 'hotmail.com',
    'hotmil.com': 'hotmail.com',
    'hotmial.com': 'hotmail.com',
    'hotmail.cm': 'hotmail.com',
    'hotmail.con': 'hotmail.com',
    'iclod.com': 'icloud.com',
    'icloud.co': 'icloud.com',
    'icloud.con': 'icloud.com',
    'redifmail.com': 'rediffmail.com',
    'rediffmal.com': 'rediffmail.com',
    'protonmal.com': 'protonmail.com',
  };

  static const Set<String> _blockedDomains = {
    'example.com',
    'example.org',
    'example.net',
    'test.com',
    'fake.com',
    'invalid.com',
    'localhost.com',
    'tempmail.com',
    'tempmail.org',
    'tempmail.net',
    'temp-mail.org',
    'temp-mail.io',
    'tempmailo.com',
    'tmpmail.org',
    'tmpmail.net',
    'mailinator.com',
    'yopmail.com',
    'yopmail.fr',
    'guerrillamail.com',
    'guerrillamail.org',
    '10minutemail.com',
    '10minutemail.net',
    'trashmail.com',
    'dispostable.com',
    'getnada.com',
    'nada.email',
    'fakeinbox.com',
    'sharklasers.com',
    'throwawaymail.com',
    'maildrop.cc',
    'mohmal.com',
    'emailondeck.com',
    'mintemail.com',
    'mytemp.email',
    'burnermail.io',
  };

  static String? validateName(String raw) {
    final v = raw.trim();
    if (v.isEmpty) return 'Please enter your name.';
    if (v.length < 2) return 'Name must be at least 2 characters.';
    if (v.length > 40) return 'Keep your name under 40 characters.';
    if (!_hasLetter.hasMatch(v) || !_nameAllowed.hasMatch(v)) {
      return 'Use letters only for your name.';
    }
    return null;
  }

  static String? validateEmail(String raw) {
    final v = raw.trim().toLowerCase();
    if (v.isEmpty) return 'Please enter your email address.';
    if (v.contains(RegExp(r'\s'))) return 'Email cannot contain spaces.';

    final parts = v.split('@');
    if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) {
      return 'Enter a valid email (e.g. name@gmail.com).';
    }

    final local = parts[0];
    final domain = parts[1];

    if (local.length > 64 ||
        local.startsWith('.') ||
        local.endsWith('.') ||
        local.contains('..') ||
        !_localRe.hasMatch(local)) {
      return 'Enter a valid email (e.g. name@gmail.com).';
    }

    if (domain.length > 253 ||
        domain.startsWith('.') ||
        domain.endsWith('.') ||
        domain.contains('..')) {
      return 'Enter a valid email domain (e.g. gmail.com).';
    }

    final labels = domain.split('.');
    if (labels.length < 2 || !_tldRe.hasMatch(labels.last)) {
      return 'Enter a valid email domain (e.g. gmail.com).';
    }
    for (final label in labels) {
      if (label.isEmpty ||
          label.startsWith('-') ||
          label.endsWith('-') ||
          !_labelRe.hasMatch(label)) {
        return 'Enter a valid email domain (e.g. gmail.com).';
      }
    }

    final suggested = _typoDomains[domain];
    if (suggested != null) {
      return 'Invalid domain "$domain" — did you mean $local@$suggested?';
    }
    if (_blockedDomains.contains(domain) ||
        domain.endsWith('.local') ||
        domain.endsWith('.test') ||
        domain.endsWith('.invalid')) {
      return 'Disposable or test email addresses are not allowed.';
    }
    return null;
  }

  /// Checks real DNS MX records so undeliverable/fake domains are rejected
  /// before calling Supabase SMTP.
  static Future<String?> verifyEmailDomain(String raw) async {
    final syntax = validateEmail(raw);
    if (syntax != null) return syntax;

    final domain = raw.trim().toLowerCase().split('@').last;

    final dohGoogle = await _queryMxDoH(
      Uri.https('dns.google', '/resolve', {'name': domain, 'type': 'MX'}),
    );
    if (dohGoogle != null) {
      return dohGoogle
          ? null
          : 'Email domain "$domain" cannot receive emails. Check for typos.';
    }

    final dohCloudflare = await _queryMxDoH(
      Uri.https('cloudflare-dns.com', '/dns-query', {
        'name': domain,
        'type': 'MX',
      }),
      headers: const {'Accept': 'application/dns-json'},
    );
    if (dohCloudflare != null) {
      return dohCloudflare
          ? null
          : 'Email domain "$domain" cannot receive emails. Check for typos.';
    }

    // Fallback when DoH endpoints are unreachable.
    try {
      final res = await InternetAddress.lookup(
        domain,
      ).timeout(const Duration(seconds: 3));
      if (res.isNotEmpty) return null;
      return 'Email domain "$domain" could not be found.';
    } on SocketException {
      try {
        await InternetAddress.lookup(
          'google.com',
        ).timeout(const Duration(seconds: 2));
        return 'Email domain "$domain" could not be found. Check for typos.';
      } catch (_) {
        return 'No internet connection.';
      }
    } catch (_) {
      return null;
    }
  }

  /// Returns `true` if valid MX records exist, `false` if DNS confirms no MX /
  /// NXDOMAIN, or `null` if the lookup itself failed/timed out.
  static Future<bool?> _queryMxDoH(
    Uri uri, {
    Map<String, String>? headers,
  }) async {
    try {
      final resp = await http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 3));
      if (resp.statusCode != 200) return null;
      final body = jsonDecode(resp.body);
      if (body is! Map) return null;
      final status = body['Status'];
      if (status == 3) return false; // NXDOMAIN
      if (status != 0) return null;
      final answers = body['Answer'];
      if (answers is! List || answers.isEmpty) return false;
      final hasMx = answers.any((a) => a is Map && a['type'] == 15);
      return hasMx;
    } catch (_) {
      return null;
    }
  }

  static String? validatePassword(String raw, {bool isSignUp = false}) {
    if (raw.isEmpty) return 'Please enter your password.';
    if (raw.length < 6) return 'Password must be at least 6 characters.';
    if (isSignUp) {
      if (raw.contains(' ')) return 'Password cannot contain spaces.';
      if (!_hasLetter.hasMatch(raw) || !_hasDigit.hasMatch(raw)) {
        return 'Include at least 1 letter and 1 number.';
      }
    }
    return null;
  }

  static ({int level, String label}) passwordStrength(String raw) {
    if (raw.isEmpty) return (level: 0, label: '');
    if (raw.contains(' ')) return (level: 1, label: 'Weak');
    var score = 0;
    if (raw.length >= 6) score += 1;
    if (_hasLetter.hasMatch(raw) && _hasDigit.hasMatch(raw)) score += 1;
    if (raw.length >= 10 || RegExp(r'[^a-zA-Z0-9]').hasMatch(raw)) score += 1;
    if (score <= 1) return (level: 1, label: 'Weak');
    if (score == 2) return (level: 2, label: 'Good');
    return (level: 3, label: 'Strong');
  }
}
