import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/network/connectivity_status.dart';
import '../../../../core/theme/app_colors.dart';
import 'glass_chip.dart';

class HomeTopBar extends StatelessWidget {
  const HomeTopBar({
    super.key,
    required this.profileInitial,
    required this.restrictionsLabel,
    this.onProfileTap,
    this.onSwitchCameraTap,
  });

  final String profileInitial;
  final String restrictionsLabel;
  final VoidCallback? onProfileTap;
  final VoidCallback? onSwitchCameraTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Flexible(flex: 2, child: _ConnectionChip()),
          const SizedBox(width: 8),
          Flexible(
            flex: 3,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SwitchCameraButton(onTap: onSwitchCameraTap),
                const SizedBox(width: 8),
                Flexible(
                  child: GlassChip(
                    leadingPadding: 6,
                    leading: _Avatar(initial: profileInitial),
                    label: restrictionsLabel,
                    onTap: onProfileTap,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchCameraButton extends StatelessWidget {
  const _SwitchCameraButton({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.glass,
      shape: CircleBorder(side: BorderSide(color: AppColors.glassBorder)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: const SizedBox(
          width: 44,
          height: 44,
          child: Icon(
            Icons.cameraswitch_outlined,
            size: 20,
            color: AppColors.text,
          ),
        ),
      ),
    );
  }
}

class _ConnectionChip extends StatefulWidget {
  const _ConnectionChip();

  @override
  State<_ConnectionChip> createState() => _ConnectionChipState();
}

class _ConnectionChipState extends State<_ConnectionChip> {
  bool _isOnline = false;
  late final StreamSubscription<bool> _subscription;

  @override
  void initState() {
    super.initState();
    ConnectivityStatus.isOnline.then(_update);
    _subscription = ConnectivityStatus.onChanged.listen(_update);
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  void _update(bool isOnline) {
    if (mounted) setState(() => _isOnline = isOnline);
  }

  @override
  Widget build(BuildContext context) {
    return GlassChip(
      leading: const _StatusDot(),
      label: _isOnline ? 'Online' : 'Offline · base local',
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.brand,
        boxShadow: [
          BoxShadow(
            color: AppColors.brand.withValues(alpha: 0.7),
            blurRadius: 8,
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initial});

  final String initial;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.brand,
      ),
      child: initial.isEmpty
          ? const Icon(Icons.person_rounded, size: 16, color: AppColors.ink)
          : Text(
              initial,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                height: 14 / 12,
                color: AppColors.ink,
              ),
            ),
    );
  }
}
