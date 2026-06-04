import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_card.dart';

class PaymentMethodsScreen extends StatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  String _defaultPayment = 'cash';
  final double _balance = 0;

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;
    final amber = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 56,
                child: Row(
                  children: [
                    IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(Icons.arrow_back_ios_new,
                            size: 20, color: text)),
                    Expanded(
                        child: Text('Payment Methods',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.plusJakartaSans(
                                color: text,
                                fontSize: 20,
                                fontWeight: FontWeight.w800))),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GlassCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text('Wallet Balance',
                                  style: GoogleFonts.plusJakartaSans(
                                      color: glass.textSecondary,
                                      fontSize: 13)),
                              const SizedBox(height: 4),
                              Text('₦${_balance.toStringAsFixed(2)}',
                                  style: GoogleFonts.plusJakartaSans(
                                      color: text,
                                      fontSize: 32,
                                      fontWeight: FontWeight.w800)),
                            ])),
                        Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                                color: amber.withValues(alpha: 0.14),
                                shape: BoxShape.circle),
                            child: Icon(Icons.account_balance_wallet_rounded,
                                color: amber, size: 28)),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                            child: ElevatedButton(
                                onPressed: () =>
                                    _snack('Add money coming soon'),
                                style: ElevatedButton.styleFrom(
                                    shape: const StadiumBorder()),
                                child: Text('Add Money',
                                    style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.w800)))),
                        const SizedBox(width: 10),
                        Expanded(
                            child: OutlinedButton(
                                onPressed: _balance <= 0
                                    ? null
                                    : () => _snack('Withdraw coming soon'),
                                style: OutlinedButton.styleFrom(
                                    shape: const StadiumBorder(),
                                    foregroundColor: text,
                                    side: BorderSide(
                                        color: _balance <= 0
                                            ? glass.textSecondary
                                                .withValues(alpha: 0.3)
                                            : glass.glassBorder)),
                                child: Text('Withdraw',
                                    style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.w800)))),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              _SectionHeader(
                  title: 'Saved Cards',
                  action: 'Add card +',
                  onTap: () => _snack('Add card coming soon')),
              GlassCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(22),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.credit_card_outlined,
                          size: 48, color: glass.textSecondary),
                      const SizedBox(height: 12),
                      Text('No saved cards',
                          style: GoogleFonts.plusJakartaSans(
                              color: text,
                              fontSize: 16,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text('Add a card for faster checkout',
                          style: GoogleFonts.plusJakartaSans(
                              color: glass.textSecondary, fontSize: 13)),
                      const SizedBox(height: 14),
                      TextButton(
                          onPressed: () => _snack('Add card coming soon'),
                          child: Text('Add Card',
                              style: GoogleFonts.plusJakartaSans(
                                  color: amber, fontWeight: FontWeight.w800))),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text('Default Payment',
                  style: GoogleFonts.plusJakartaSans(
                      color: text, fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              GlassCard(
                borderRadius: 20,
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _PaymentOption(
                        icon: Icons.money_rounded,
                        title: 'Pay with Cash',
                        selected: _defaultPayment == 'cash',
                        enabled: true,
                        onTap: () => setState(() => _defaultPayment = 'cash')),
                    Divider(height: 1, color: glass.glassBorder),
                    _PaymentOption(
                        icon: Icons.credit_card_rounded,
                        title: 'Pay with Card',
                        subtitle: 'Add a card first',
                        selected: _defaultPayment == 'card',
                        enabled: false,
                        onTap: () {}),
                  ],
                ),
              ),
              if (!isDark) const SizedBox(height: 2),
            ],
          ),
        ),
      ),
    );
  }

  void _snack(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String action;
  final VoidCallback onTap;

  const _SectionHeader(
      {required this.title, required this.action, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).colorScheme.onSurface;
    final amber = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        Expanded(
            child: Text(title,
                style: GoogleFonts.plusJakartaSans(
                    color: text, fontSize: 16, fontWeight: FontWeight.w800))),
        GestureDetector(
            onTap: onTap,
            child: Text(action,
                style: GoogleFonts.plusJakartaSans(
                    color: amber, fontSize: 13, fontWeight: FontWeight.w800))),
      ]),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _PaymentOption(
      {required this.icon,
      required this.title,
      this.subtitle,
      required this.selected,
      required this.enabled,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;
    final color = enabled ? text : glass.textSecondary;
    return Material(
      color: Colors.transparent,
      child: ListTile(
        onTap: enabled ? onTap : null,
        leading: Icon(icon, color: color),
        title: Text(title,
            style: GoogleFonts.plusJakartaSans(
                color: color, fontSize: 14, fontWeight: FontWeight.w700)),
        subtitle: subtitle == null
            ? null
            : Text(subtitle!,
                style: GoogleFonts.plusJakartaSans(
                    color: glass.textSecondary, fontSize: 11)),
        trailing: Icon(
            selected
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
            color: selected
                ? Theme.of(context).colorScheme.primary
                : glass.textSecondary),
      ),
    );
  }
}
