import '../../core/constants/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../providers/auth_provider.dart';
import '../home/lobby_screen.dart';

class ShareFriendsScreen extends StatefulWidget {
  const ShareFriendsScreen({super.key});

  @override
  State<ShareFriendsScreen> createState() => _ShareFriendsScreenState();
}

class _ShareFriendsScreenState extends State<ShareFriendsScreen> {
  void _copyInviteLink(String link) {
    Clipboard.setData(ClipboardData(text: link));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Lyen envitasyon an kopye avèk siksè!'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _shareInvite(String inviteLink, String code) {
    final msg =
        'Vin jwe LidoLakay ansanm avèk mwen! Telechaje epi enskri ak lyen envitasyon mwen an: $inviteLink (Kòd: $code)';
    Share.share(msg);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    final rawCode = (user?.referralCode.isNotEmpty ?? false)
        ? user!.referralCode.trim().toUpperCase()
        : '8F3K9';
    final inviteLink = 'https://lido-lakay-3659.web.app/?ref=$rawCode';
    final avatarUrl = AppConstants.resolveMediaUrl(user?.avatarUrl);

    const int invitedCount = 0;
    const int registeredCount = 0;
    const int bonusCount = 0;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0D6EFD),
              Color(0xFF0648C7),
              Color(0xFF032888),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _TopNavCircle(
                      icon: Icons.arrow_back_ios_new_rounded,
                      bgColors: const [Color(0xFFFFE047), Color(0xFFFFB300)],
                      iconColor: const Color(0xFF06237A),
                      borderColor: const Color(0xFFFFF59D),
                      onTap: () => Navigator.maybePop(context),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1565C0), Color(0xFF082D86)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFFFD11A), width: 2.2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: RichText(
                            text: const TextSpan(
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                              children: [
                                TextSpan(text: 'Lido', style: TextStyle(color: Color(0xFFFFD11A))),
                                TextSpan(text: 'Lakay', style: TextStyle(color: Colors.white)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFC815),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Jwe • Amize • Pataje',
                            style: TextStyle(
                              color: Color(0xFF06237A),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    _TopNavCircle(
                      icon: Icons.home_rounded,
                      bgColors: const [Color(0xFF1E88E5), Color(0xFF0D47A1)],
                      iconColor: Colors.white,
                      borderColor: const Color(0xFF90CAF9),
                      onTap: () {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => const LobbyScreen()),
                          (_) => false,
                        );
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 7),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF0D47A1), Color(0xFF052275)],
                            ),
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: const Color(0xFFFFD11A), width: 2.2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.28),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.person_add_alt_1_rounded, color: Color(0xFFFFD11A), size: 24),
                              SizedBox(width: 8),
                              Text(
                                'Envite Zanmi',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF1976D2), Color(0xFF0A389E)],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFF64B5F6), width: 1.6),
                        ),
                        child: Row(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 74,
                                  height: 74,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: const Color(0xFFFFD11A), width: 2.6),
                                    color: const Color(0xFF0D47A1),
                                  ),
                                  child: ClipOval(
                                    child: avatarUrl.isNotEmpty
                                        ? Image.network(
                                            avatarUrl,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                const Icon(Icons.person_rounded, color: Colors.white, size: 42),
                                          )
                                        : const Icon(Icons.person_rounded, color: Colors.white, size: 42),
                                  ),
                                ),
                                Positioned(
                                  bottom: -2,
                                  right: -4,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFC815),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 1.5),
                                    ),
                                    child: const Icon(Icons.casino_rounded, color: Color(0xFF06237A), size: 16),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.2),
                                          blurRadius: 6,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: const Text(
                                      'Envite zanmi ou yo\njwe ansanm avèk ou !',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Color(0xFF072166),
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w900,
                                        height: 1.15,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                    children: [
                                      _MiniFriendBadge(color: Color(0xFF2E7D32)),
                                      _MiniFriendBadge(color: Color(0xFFD81B60)),
                                      _MiniFriendBadge(color: Color(0xFFF9A825)),
                                      _MiniFriendBadge(color: Color(0xFF6A1B9A)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F8FF),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFF90CAF9), width: 1.8),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 6, offset: const Offset(0, 3)),
                          ],
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 5),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF1565C0), Color(0xFF072166)],
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Pataje Lyen an',
                                style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900),
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Klike sou youn nan opsyon sa yo pou envite zanmi ou yo :',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFF072166),
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _ShareChannelTile(
                                  label: 'WhatsApp',
                                  icon: Icons.chat_rounded,
                                  colors: const [Color(0xFF39D353), Color(0xFF128C7E)],
                                  onTap: () => _shareInvite(inviteLink, rawCode),
                                ),
                                const SizedBox(width: 8),
                                _ShareChannelTile(
                                  label: 'Messenger',
                                  icon: Icons.bolt_rounded,
                                  colors: const [Color(0xFF00B2FF), Color(0xFF006AFF)],
                                  onTap: () => _shareInvite(inviteLink, rawCode),
                                ),
                                const SizedBox(width: 8),
                                _ShareChannelTile(
                                  label: 'SMS',
                                  icon: Icons.sms_rounded,
                                  colors: const [Color(0xFF29B6F6), Color(0xFF0277BD)],
                                  onTap: () => _shareInvite(inviteLink, rawCode),
                                ),
                                const SizedBox(width: 8),
                                _ShareChannelTile(
                                  label: 'Lòt Opsyon',
                                  icon: Icons.share_rounded,
                                  colors: const [Color(0xFFAB47BC), Color(0xFF6A1B9A)],
                                  onTap: () => _shareInvite(inviteLink, rawCode),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F8FF),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF90CAF9), width: 1.6),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.link_rounded, color: Color(0xFF0D47A1), size: 32),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Lyen Telechajman & Envitasyon (Kòd: $rawCode):',
                                    style: const TextStyle(
                                      color: Color(0xFF072166),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE3ECFF),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Text(
                                      inviteLink,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF072166),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFC815),
                                foregroundColor: const Color(0xFF072166),
                                elevation: 2,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  side: const BorderSide(color: Color(0xFFFFF59D), width: 1.5),
                                ),
                              ),
                              onPressed: () => _copyInviteLink(inviteLink),
                              icon: const Icon(Icons.copy_rounded, color: Color(0xFF0D47A1), size: 18),
                              label: const Text(
                                'Kopye',
                                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F8FF),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF90CAF9), width: 1.6),
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF1565C0), Color(0xFF072166)],
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.emoji_events_rounded, color: Color(0xFFFFD11A), size: 18),
                                  SizedBox(width: 6),
                                  Text(
                                    'Envitasyon Mwen yo',
                                    style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                const Expanded(
                                  child: _InviteStatCell(
                                    icon: Icons.groups_rounded,
                                    iconColor: Color(0xFF1565C0),
                                    count: '$invitedCount',
                                    label: 'Zanmi Envite',
                                  ),
                                ),
                                Container(width: 1, height: 42, color: const Color(0xFFBBDEFB)),
                                const Expanded(
                                  child: _InviteStatCell(
                                    icon: Icons.check_circle_rounded,
                                    iconColor: Color(0xFF1DB954),
                                    count: '$registeredCount',
                                    label: 'Enskri',
                                  ),
                                ),
                                Container(width: 1, height: 42, color: const Color(0xFFBBDEFB)),
                                const Expanded(
                                  child: _InviteStatCell(
                                    icon: Icons.card_giftcard_rounded,
                                    iconColor: Color(0xFFE53935),
                                    count: '$bonusCount',
                                    label: 'Bonis Resevwa',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F8FF),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF90CAF9), width: 1.6),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Zanmi Mwen yo',
                                  style: TextStyle(
                                    color: Color(0xFF072166),
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => _shareInvite(inviteLink, rawCode),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Wè Tout',
                                        style: TextStyle(
                                          color: Color(0xFF0D47A1),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Icon(Icons.chevron_right_rounded, color: Color(0xFF0D47A1), size: 18),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (invitedCount == 0)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                  'Ou poko gen zanmi enskri ak lyen ou an.\nPataje lyen an pou w envite zanmi w yo!',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Color(0xFF2B4C8C), fontSize: 12.5, fontWeight: FontWeight.w700),
                                ),
                              )
                            else
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: List.generate(
                                  invitedCount > 5 ? 5 : invitedCount,
                                  (i) => _OnlineFriendAvatar(name: 'Zanmi ${i + 1}'),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0D47A1), Color(0xFF1976D2), Color(0xFF06237A)],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFFFFD11A), width: 2.5),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4)),
                          ],
                        ),
                        child: const Row(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.center,
                              children: [
                                Icon(Icons.card_giftcard_rounded, color: Color(0xFFFF5252), size: 40),
                                Positioned(
                                  bottom: -4,
                                  right: -6,
                                  child: Icon(Icons.monetization_on_rounded, color: Color(0xFFFFC815), size: 20),
                                ),
                              ],
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Envite plis zanmi,\nresevwa plis bonis !',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Color(0xFFFFE047),
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w900,
                                  height: 1.15,
                                ),
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(Icons.star_rounded, color: Color(0xFFFFD11A), size: 34),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopNavCircle extends StatelessWidget {
  final IconData icon;
  final List<Color> bgColors;
  final Color iconColor;
  final Color borderColor;
  final VoidCallback onTap;

  const _TopNavCircle({
    required this.icon,
    required this.bgColors,
    required this.iconColor,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: bgColors),
          border: Border.all(color: borderColor, width: 2),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 6, offset: const Offset(0, 3)),
          ],
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
    );
  }
}

class _MiniFriendBadge extends StatelessWidget {
  final Color color;
  const _MiniFriendBadge({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: Border.all(color: const Color(0xFFFFD11A), width: 1.8),
      ),
      child: const Icon(Icons.person_rounded, color: Colors.white, size: 20),
    );
  }
}

class _ShareChannelTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;

  const _ShareChannelTile({
    required this.label,
    required this.icon,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 1.5),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 5, offset: const Offset(0, 3)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.2),
                ),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InviteStatCell extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String count;
  final String label;

  const _InviteStatCell({
    required this.icon,
    required this.iconColor,
    required this.count,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 5),
            Text(
              count,
              style: const TextStyle(color: Color(0xFF072166), fontSize: 20, fontWeight: FontWeight.w900),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Color(0xFF0D3B8E), fontSize: 11, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _OnlineFriendAvatar extends StatelessWidget {
  final String name;
  const _OnlineFriendAvatar({required this.name});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF1565C0),
                border: Border.all(color: const Color(0xFFFFB300), width: 2),
              ),
              child: const Icon(Icons.person_rounded, color: Colors.white, size: 28),
            ),
            Positioned(
              bottom: 1,
              right: 1,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: const Color(0xFF1DB954),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Color(0xFF072166), fontSize: 11.5, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}