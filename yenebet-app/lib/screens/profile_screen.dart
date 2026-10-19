// SCREEN: Profile
// (Moved verbatim from the single-file version; widget code is unchanged.)
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/core.dart';
import '../features/profile/application/profile_details_controller.dart';
import '../widgets/shell.dart';

// ═════════════════════════ SCREEN 3: PROFILE ═════════════════════════
typedef ProfileSaveCallback = Future<bool> Function(ProfileDetails details);
typedef AccountDeletionCallback = Future<String?> Function(String password);

class RingP extends CustomPainter {
  final double p;
  RingP(this.p);
  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero), r = s.width / 2;
    c.drawCircle(ctr, r, Paint()..color = C.line);
    c.drawArc(Rect.fromCircle(center: ctr, radius: r), -math.pi / 2, 2 * math.pi * p, true, Paint()..color = C.mint);
    c.drawCircle(ctr, 40, Paint()..color = C.card);
  }

  @override
  bool shouldRepaint(RingP o) => o.p != p;
}

class ProfileScreen extends StatefulWidget {
  final ProfileDetails details;
  final String userRole, location, themeName, languageName;
  final String? errorMessage;
  final bool isVerifiedContact, isSaving, sellerEnabled, hasUpcomingViewing;
  final double completion;
  final int savedHomesCount;
  final List<(String, String)> recentActivities;
  final String upcomingTitle, upcomingLocation, upcomingDay, upcomingMonth, upcomingTime;
  final ProfileSaveCallback? onSaveProfile;
  final VoidCallback? onPickPhoto, onRemovePhoto, onViewFavorites, onSwitchAccount;
  final VoidCallback? onSignOut, onReschedule, onDirections, onThemeTap, onLanguageTap;
  final AccountDeletionCallback? onDeleteAccount;

  const ProfileScreen({
    super.key,
    this.details = const ProfileDetails(
      fullName: 'Nathan Feyisa',
      fatherName: 'Feyisa',
      phoneNumber: '0921990808',
      email: 'nathanfeyisa6@gmail.com',
    ),
    this.userRole = 'Renter',
    this.location = 'Bole, Addis Ababa',
    this.themeName = 'System',
    this.languageName = 'System',
    this.errorMessage,
    this.isVerifiedContact = true,
    this.isSaving = false,
    this.sellerEnabled = false,
    this.hasUpcomingViewing = true,
    this.completion = .75,
    this.savedHomesCount = 3,
    this.recentActivities = const [
      ('Booked a viewing for Modern 2-bedroom apartment', 'Today'),
      ('Messaged the owner of Cozy studio, Sarbet', 'Yesterday'),
      ('Saved Family villa with private garden', '2 days ago'),
    ],
    this.upcomingTitle = 'Modern 2-bedroom apartment',
    this.upcomingLocation = 'Bole Medhanialem, Addis Ababa',
    this.upcomingDay = '10',
    this.upcomingMonth = 'OCT',
    this.upcomingTime = '14:00',
    this.onSaveProfile,
    this.onPickPhoto,
    this.onRemovePhoto,
    this.onViewFavorites,
    this.onSwitchAccount,
    this.onSignOut,
    this.onReschedule,
    this.onDirections,
    this.onThemeTap,
    this.onLanguageTap,
    this.onDeleteAccount,
  });
  @override
  State<ProfileScreen> createState() => _ProfS();
}

class _ProfS extends State<ProfileScreen> {
  bool edit = false, sw = false;
  late TextEditingController _nameController;
  late TextEditingController _fatherNameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.details.fullName);
    _fatherNameController =
        TextEditingController(text: widget.details.fatherName);
    _phoneController = TextEditingController(text: widget.details.phoneNumber);
    _emailController = TextEditingController(text: widget.details.email);
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.details != widget.details) _syncControllers();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _fatherNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _syncControllers() {
    _nameController.text = widget.details.fullName;
    _fatherNameController.text = widget.details.fatherName;
    _phoneController.text = widget.details.phoneNumber;
    _emailController.text = widget.details.email;
  }

  Future<void> _saveProfile() async {
    final callback = widget.onSaveProfile;
    final saved = callback == null
        ? true
        : await callback(ProfileDetails(
            fullName: _nameController.text,
            fatherName: _fatherNameController.text,
            phoneNumber: _phoneController.text,
            email: _emailController.text,
            avatarUrl: widget.details.avatarUrl,
          ));
    if (saved && mounted) setState(() => edit = false);
  }

  Future<void> _deleteProfile(BuildContext context) async {
    final callback = widget.onDeleteAccount;
    if (callback == null) return;
    final passwordController = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete account?'),
        content: TextField(
          controller: passwordController,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Confirm with password'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(context, passwordController.text),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    passwordController.dispose();
    if (password == null || password.isEmpty || !context.mounted) return;
    final error = await callback(password);
    if (!context.mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  Widget bt(Widget child, {Gradient? grad, bool hov = true}) => Hov(r: 24, lift: 3, b: (h) => Glass(child, r: 24, blur: 22, op: .56, grad: grad, bd: h ? a(C.mint, .6) : C.line, pad: const EdgeInsets.all(22)));

  Widget row(IconData i, String b, String v, {bool chev = false, VoidCallback? onTap}) => GestureDetector(onTap: onTap, child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: C.raise, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.line)),
        child: Row(children: [
          iconBox(i),
          gw(14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(b, style: mn(12, w: w7, c: C.t2, ls: .72)), Text(v, style: mn(16, w: w7))])),
          if (chev) const Icon(Icons.chevron_right, color: C.t2),
        ]),
      ));

  Widget brow(BuildContext c, List<(int, Widget)> cs) {
    if (narrow(c)) return Column(children: [for (final x in cs) Padding(padding: const EdgeInsets.only(bottom: 16), child: x.$2)]);
    return IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (var i = 0; i < cs.length; i++) ...[if (i > 0) gw(16), Expanded(flex: cs[i].$1, child: cs[i].$2)]]));
  }

  Widget step(String t) => pill(t, bg: C.raise, fg: C.t2, bd: C.line, pad: const EdgeInsets.symmetric(horizontal: 10, vertical: 4));
  Widget thumb(List<Color> g, bool first) => Container(width: 64, height: 64, margin: EdgeInsets.only(left: first ? 0 : -16), decoration: BoxDecoration(gradient: lg(g), borderRadius: BorderRadius.circular(16), border: Border.all(color: C.card, width: 3)));
  Widget fld(String l, TextEditingController controller, [TextInputType? k]) => Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          lbl(l),
          gap(8),
          TextFormField(
            controller: controller, keyboardType: k, style: mn(16, w: w7),
            decoration: InputDecoration(filled: true, fillColor: C.raise, contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: C.line)), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: C.mint))),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final cover = Rise(
      Container(
        decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(28), border: Border.all(color: C.line)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Column(children: [
            SizedBox(
              height: 170, width: double.infinity,
              child: Stack(children: [
                Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: lg(const [Color(0xFF5AAEE8), Color(0xFF1B4E80)], 135, const [0, .75])))),
                Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(center: const Alignment(-.64, -.8), radius: .55, colors: [a(C.mint, .55), a(C.mint, 0)])))),
                Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(center: const Alignment(.7, .8), radius: .5, colors: [a(const Color(0xFFFFC478), .4), a(const Color(0xFFFFC478), 0)])))),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 26),
              child: Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 22, runSpacing: 16, children: [
                SizedBox(
                  width: 116, height: 56,
                  child: Stack(clipBehavior: Clip.none, children: [
                    Positioned(
                      top: -60,
                      child: GestureDetector(
                        onTap: widget.isSaving ? null : widget.onPickPhoto,
                        child: Container(
                          width: 116,
                          height: 116,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: lg(const [
                              Color(0xFF3FAE86),
                              Color(0xFF1B4E80)
                            ]),
                            border: Border.all(color: C.card, width: 4),
                            boxShadow: [
                              const BoxShadow(color: C.mint, spreadRadius: 7),
                              BoxShadow(color: a(C.mint, .35), blurRadius: 40)
                            ],
                          ),
                          child: Stack(clipBehavior: Clip.none, children: [
                            if (widget.details.avatarUrl != null &&
                                widget.details.avatarUrl!.isNotEmpty)
                              Positioned.fill(
                                child: ClipOval(
                                  child: Image.network(
                                    widget.details.avatarUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        const SizedBox(),
                                  ),
                                ),
                              )
                            else
                              Center(
                                child: Text(
                                  widget.details.fullName.isEmpty
                                      ? 'N'
                                      : widget.details.fullName[0]
                                          .toUpperCase(),
                                  style: mn(44, w: w8),
                                ),
                              ),
                            Positioned(
                              right: -2,
                              bottom: -2,
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: C.mint,
                                  border: Border.all(color: C.card, width: 3),
                                ),
                                child: const Icon(
                                  Icons.camera_alt_outlined,
                                  size: 16,
                                  color: C.ink,
                                ),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.details.fullName, style: fr(36)),
                    gap(10),
                    Wrap(spacing: 8, runSpacing: 8, children: [softPill('${widget.userRole} account'), if (widget.isVerifiedContact) pill('Verified contact', fg: C.body, bd: C.line)]),
                  ]),
                ),
                Btn('Edit profile', p: true, on: () => setState(() => edit = true)),
              ]),
            ),
          ]),
        ),
      ),
    );

    final owner = Rise(d: 80, bt(grad: lg([a(C.mint, .12), C.card], 160, const [0, .6]), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [iconBox(Icons.swap_horiz), gw(12), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [lbl('ACCOUNT TYPE'), Text(widget.sellerEnabled ? 'Renter and seller' : '${widget.userRole} only', style: mn(20, w: w8))])]),
      gap(14),
      Text(widget.sellerEnabled ? 'Seller mode is enabled for this account.' : "This account can search, save and message. Enable seller mode to list properties.", style: mn(14, c: C.body, h: 1.6)),
      gap(14),
      Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [step('1 Sign out'), Text('→', style: mn(12, w: w7, c: C.mint)), step('2 Choose Owner'), Text('→', style: mn(12, w: w7, c: C.mint)), step('3 Sign in')]),
      gap(14),
      Btn(widget.sellerEnabled ? 'Switch to an owner account' : 'Enable seller mode', p: true, full: true, on: () => setState(() => sw = true)),
    ])));

    final saved = Rise(d: 140, bt(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [lbl('SAVED HOMES'), GestureDetector(onTap: widget.onViewFavorites, child: Text('View favorites', style: mn(14, w: w7, c: C.mint)))]),
      gap(14),
      Text('${widget.savedHomesCount}', style: fr(56, c: C.mint, h: 1)),
      gap(14),
      Row(children: [thumb(const [Color(0xFF5AAEE8), Color(0xFF1B4E80)], true), thumb(const [Color(0xFF4A98DD), Color(0xFF173F6C)], false), thumb(const [Color(0xFF3F86CC), Color(0xFF12365E)], false)]),
    ])));

    final contact = Rise(d: 200, bt(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [lbl('CONTACT'), gap(14), row(Icons.phone_outlined, 'PHONE', widget.details.phoneNumber), gap(14), row(Icons.mail_outline, 'EMAIL', widget.details.email)])));

    final location = Rise(d: 260, Hov(r: 24, lift: 3, b: (h) => ClipRRect(borderRadius: BorderRadius.circular(24), child: Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(24), border: Border.all(color: h ? a(C.mint, .6) : C.line)),
      child: CustomPaint(painter: const GridBg(36), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        lbl('LOCATION'),
        gap(14),
        Center(child: Container(width: 84, height: 84, decoration: BoxDecoration(shape: BoxShape.circle, color: a(C.mint, .14), border: Border.all(color: a(C.mint, .4))), child: const Icon(Icons.location_on, color: C.mint, size: 32))),
        gap(14),
        Text(widget.location, style: mn(16, w: w8)),
      ])),
    ))));

    final ring = Rise(d: 300, bt(Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
      Align(alignment: Alignment.centerLeft, child: lbl('PROFILE')),
      gap(14),
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: .75), duration: const Duration(milliseconds: 2800), curve: const Interval(.22, 1, curve: ease),
        builder: (_, v, __) => Container(width: 104, height: 104, decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: a(C.mint, .15), blurRadius: 30)]), child: CustomPaint(painter: RingP(v), child: Center(child: Text('${(widget.completion * 100).round()}%', style: mn(22, w: w8, c: C.mint))))),
      ),
      gap(14),
      Text.rich(textAlign: TextAlign.center, TextSpan(style: mn(14, w: w6, c: C.body, h: 1.5), children: [TextSpan(text: '${(widget.completion * 4).round()} of 4 steps done.\n'), TextSpan(text: widget.details.avatarUrl == null ? 'Add a profile photo' : 'Profile looks complete', style: mn(14, w: w7, c: C.mint, h: 1.5)), if (widget.details.avatarUrl == null) const TextSpan(text: ' to finish.')])),
    ])));

    final up = Rise(d: 340, bt(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      lbl(widget.hasUpcomingViewing ? 'UPCOMING VIEWING' : 'VIEWING'),
      gap(14),
      Row(children: [
        Container(width: 76, padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: C.mint, borderRadius: BorderRadius.circular(18)), child: Column(children: [Text(widget.hasUpcomingViewing ? widget.upcomingDay : '—', style: mn(30, w: w8, c: C.ink, h: 1.1)), Text(widget.hasUpcomingViewing ? widget.upcomingMonth : '', style: mn(12, w: w8, c: C.ink))])),
        gw(16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.upcomingTitle, style: mn(18, w: w8)), gap(4), Text(widget.hasUpcomingViewing ? '${widget.upcomingLocation} · ${widget.upcomingTime}' : widget.upcomingLocation, style: mn(14, c: C.t2))])),
      ]),
      gap(14),
      Row(children: [Expanded(child: Btn(widget.hasUpcomingViewing ? 'Reschedule' : 'Book a viewing', on: widget.onReschedule)), const SizedBox(width: 10), Expanded(child: Btn('Get directions', p: true, on: widget.onDirections))]),
    ])));

    final recent = Rise(d: 380, bt(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      lbl('RECENT ACTIVITY'),
      gap(14),
      Stack(children: [
        Positioned(left: 10, top: 8, bottom: 8, width: 2, child: Container(color: C.line)),
        Padding(
          padding: const EdgeInsets.only(left: 30),
          child: Column(children: [
            if (widget.recentActivities.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text('No recent activity yet.', style: mn(15, c: C.t2)),
              ),
            for (final e in widget.recentActivities)
              Padding(
                padding: EdgeInsets.only(bottom: e.$2 == '2 days ago' ? 0 : 18),
                child: Stack(clipBehavior: Clip.none, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Text(e.$1, style: mn(15))), gw(12), Text(e.$2, style: mn(13, c: C.t2))]),
                  Positioned(left: -26, top: 5, child: Container(width: 12, height: 12, decoration: BoxDecoration(shape: BoxShape.circle, color: C.mint, boxShadow: [BoxShadow(color: a(C.mint, .18), spreadRadius: 4)]))),
                ]),
              ),
          ]),
        ),
      ]),
    ])));

    final prefs = Rise(d: 420, bt(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [lbl('PREFERENCES'), gap(14), row(Icons.brightness_6_outlined, 'THEME', widget.themeName, chev: true, onTap: widget.onThemeTap), gap(14), row(Icons.language, 'LANGUAGE', widget.languageName, chev: true, onTap: widget.onLanguageTap)])));

    final session = Rise(d: 380, bt(Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      lbl('SESSION'),
      gap(14),
      Text('Signed in as ${widget.userRole.toLowerCase()} on this device. Sign out to use a different account.', style: mn(14, c: C.body, h: 1.6)),
      gap(14),
      Btn('Sign out', full: true, on: widget.onSignOut),
    ])));

    final danger = Rise(d: 440, Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      decoration: BoxDecoration(color: const Color(0xFF1A0F0E), borderRadius: BorderRadius.circular(24), border: Border.all(color: a(C.red, .35))),
      child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: 16, runSpacing: 16, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Danger zone', style: mn(16, w: w8, c: C.red)), gap(4), Text("Permanently delete your account and saved homes. This can't be undone.", style: mn(14, c: C.t2))]),
        Btn('Delete account', fg: C.red, bd: a(C.red, .5), bg: Colors.transparent, on: () => _deleteProfile(context)),
      ]),
    ));

    final scrim = Positioned.fill(child: IgnorePointer(ignoring: !edit, child: GestureDetector(onTap: () => setState(() => edit = false), child: AnimatedOpacity(opacity: edit ? 1 : 0, duration: const Duration(milliseconds: 550), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4), child: Container(color: a(const Color(0xFF050E1A), .55)))))));

    final drawer = Positioned(
      top: 0, right: 0, bottom: 0,
      child: IgnorePointer(
        ignoring: !edit,
        child: AnimatedSlide(
          offset: Offset(edit ? 0 : 1.05, 0), duration: const Duration(milliseconds: 700), curve: Curves.easeInOutCubic,
          child: Container(
            width: math.min(420, MediaQuery.of(context).size.width * .92),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(color: a(C.card, .96), border: Border(left: BorderSide(color: a(C.mint, .35))), boxShadow: const [BoxShadow(color: Color(0xCC000000), blurRadius: 60, offset: Offset(-30, 0), spreadRadius: -20)]),
            child: Material(
              color: Colors.transparent,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Edit profile', style: fr(28)), roundBtn(Icons.close, on: () => setState(() => edit = false))]),
                fld('NAME', _nameController),
                fld("FATHER'S NAME (OPTIONAL)", _fatherNameController),
                fld('PHONE', _phoneController, TextInputType.phone),
                fld('EMAIL', _emailController, TextInputType.emailAddress),
                if (widget.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      widget.errorMessage!,
                      style: mn(13, c: C.red),
                    ),
                  ),
                if (widget.details.avatarUrl != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: widget.isSaving ? null : widget.onRemovePhoto,
                      child: const Text('Remove profile photo'),
                    ),
                  ),
                const Spacer(),
                Row(children: [Expanded(child: Btn('Cancel', on: () => setState(() => edit = false))), gw(10), Expanded(flex: 14, child: Btn('Save changes', p: true, dis: widget.isSaving, on: _saveProfile))]),
              ]),
            ),
          ),
        ),
      ),
    );

    final modal = Positioned.fill(
      child: IgnorePointer(
        ignoring: !sw,
        child: AnimatedOpacity(
          opacity: sw ? 1 : 0, duration: const Duration(milliseconds: 450),
          child: Stack(children: [
            Positioned.fill(child: GestureDetector(onTap: () => setState(() => sw = false), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6), child: Container(color: a(const Color(0xFF050E1A), .65))))),
            Center(
              child: Container(
                width: 440, constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .9),
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(color: a(C.card, .95), borderRadius: BorderRadius.circular(24), border: Border.all(color: a(C.mint, .4)), boxShadow: const [BoxShadow(color: Color(0xCC000000), blurRadius: 80, offset: Offset(0, 40), spreadRadius: -20)]),
                child: Material(
                  color: Colors.transparent,
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    iconBox(Icons.logout, s: 48),
                    gap(16),
                    Text(widget.sellerEnabled ? 'Switch to seller mode?' : 'Enable seller mode?', style: fr(26)),
                    gap(16),
                    Text(widget.sellerEnabled ? 'You can switch between renter and seller features using the same account.' : 'Seller mode lets you publish property listings. By continuing, you accept the seller terms.', style: mn(15, w: w4, c: C.body, h: 1.6)),
                    gap(16),
                    Row(children: [Expanded(child: Btn('Cancel', on: () => setState(() => sw = false))), gw(10), Expanded(flex: 14, child: Btn(widget.sellerEnabled ? 'Switch to seller mode' : 'Enable seller mode', p: true, on: () { setState(() => sw = false); widget.onSwitchAccount?.call(); }))]),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );

    return Shell(
      active: 'profile',
      notif: true,
      maxW: 1040,
      over: [scrim, drawer, modal],
      child: Column(children: [
        cover, gap(16),
        brow(context, [(1, owner), (1, saved)]), gap(16),
        brow(context, [(2, contact), (1, location)]), gap(16),
        brow(context, [(1, ring), (2, up)]), gap(16),
        recent, gap(16),
        brow(context, [(1, prefs), (1, session)]), gap(16),
        danger, gap(24),
      ]),
    );
  }
}
