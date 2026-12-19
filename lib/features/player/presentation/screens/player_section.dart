import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/kbo_teams.dart';
import '../../../../core/constants/player_position.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/hero_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/bottom_nav_spacer.dart';
import '../../../../core/widgets/hero_panel.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/team_logo.dart';
import '../../../../core/widgets/toggle_chip.dart';
import '../../domain/entities/player_list_title.dart';
import '../../domain/entities/player_summary.dart';
import '../providers/player_providers.dart';
import 'player_detail_screen.dart';

/// 선수 탭 (KAN-179 예상도 full/06 players). 위쪽 면에 제목과 검색, 그 아래
/// 지금 앱의 포지션·팀 칩, `LG 선수 58명` 제목과 선수 목록 카드.
class PlayerSection extends ConsumerWidget {
  const PlayerSection({super.key});

  static const emptyMessage = '검색 결과가 없습니다.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playersAsync = ref.watch(playerListProvider);
    final query = ref.watch(playerSearchQueryProvider);
    final teamCode = ref.watch(playerTeamFilterProvider);
    final title = playerListTitle(
      searching: query.trim().isNotEmpty,
      teamVisibleName: teamCode == null ? null : kboTeamVisibleName(teamCode),
      position: ref.watch(playerPositionFilterProvider),
    );

    return ListView(
      padding: EdgeInsets.zero,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        const HeroPanel(
          padding: EdgeInsets.fromLTRB(16, 4, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '선수',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
              SizedBox(height: 14),
              _PlayerSearchField(),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const _PositionFilterChips(),
        const SizedBox(height: 8),
        const _TeamFilterChips(),
        SectionHeader(
          title: title,
          trailing: playersAsync.whenOrNull(
            data: (players) => '${players.length}명',
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
        ),
        playersAsync.when(
          data: (players) => players.isEmpty
              ? const EmptyStateCard(title: emptyMessage)
              : AppListCard(
                  children: [
                    for (final player in players)
                      _PlayerRow(player: player, query: query),
                  ],
                ),
          loading: () => const SkeletonCard(lines: 6),
          error: (error, stackTrace) => ErrorRetryCard(
            error: error,
            what: '선수 정보',
            onRetry: () => ref.invalidate(playerListProvider),
          ),
        ),
        const BottomNavSpacer(),
      ],
    );
  }
}

/// 흰 검색 칸. 글자가 있으면 오른쪽 지우기 버튼.
class _PlayerSearchField extends ConsumerStatefulWidget {
  const _PlayerSearchField();

  @override
  ConsumerState<_PlayerSearchField> createState() => _PlayerSearchFieldState();
}

class _PlayerSearchFieldState extends ConsumerState<_PlayerSearchField> {
  // 탭을 오가도 검색어가 남아 있으므로 지금 값으로 시작한다.
  late final TextEditingController _controller = TextEditingController(
    text: ref.read(playerSearchQueryProvider),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _update(String value) =>
      ref.read(playerSearchQueryProvider.notifier).update(value);

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    );
    return TextField(
      controller: _controller,
      onChanged: _update,
      textInputAction: TextInputAction.search,
      style: const TextStyle(color: AppColors.textPrimary, fontSize: 16),
      decoration: InputDecoration(
        hintText: '선수 이름',
        hintStyle: const TextStyle(color: AppColors.textFaint, fontSize: 16),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppColors.textMuted,
          size: 22,
        ),
        suffixIcon: ValueListenableBuilder(
          valueListenable: _controller,
          builder: (context, value, child) => value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: '검색어 지우기',
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.textMuted,
                    size: 20,
                  ),
                  onPressed: () {
                    _controller.clear();
                    _update('');
                  },
                ),
        ),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: border,
        enabledBorder: border,
        focusedBorder: border,
      ),
    );
  }
}

class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: children.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) => children[index],
      ),
    );
  }
}

class _PositionFilterChips extends ConsumerWidget {
  const _PositionFilterChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(playerPositionFilterProvider);
    final notifier = ref.read(playerPositionFilterProvider.notifier);
    return _ChipRow(
      children: [
        ToggleChip(
          label: '전체 포지션',
          active: selected == null,
          onTap: () => notifier.select(null),
        ),
        for (final position in PlayerPosition.values)
          ToggleChip(
            label: position.displayName,
            active: selected == position,
            onTap: () => notifier.select(position),
          ),
      ],
    );
  }
}

class _TeamFilterChips extends ConsumerWidget {
  const _TeamFilterChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(playerTeamFilterProvider);
    final notifier = ref.read(playerTeamFilterProvider.notifier);
    return _ChipRow(
      children: [
        ToggleChip(
          label: '전체 팀',
          active: selected == null,
          onTap: () => notifier.select(null),
        ),
        for (final team in kKboTeams)
          ToggleChip(
            label: team.visibleName,
            leading: TeamLogo(teamCode: team.code, size: 20),
            active: selected == team.code,
            onTap: () => notifier.select(team.code),
          ),
      ],
    );
  }
}

/// 로고, 이름(검색어 글자 강조), `LG · 외야수 · No.51`, 화살표. 누르면 선수 상세.
class _PlayerRow extends StatelessWidget {
  const _PlayerRow({required this.player, required this.query});

  final PlayerSummary player;
  final String query;

  @override
  Widget build(BuildContext context) {
    const nameStyle = TextStyle(
      color: AppColors.textPrimary,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    );
    final match = player.nameMatch(query);
    final name = player.name;
    return InkWell(
      onTap: () => context.pushNamed(
        PlayerDetailScreen.routeName,
        pathParameters: {'id': player.id},
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              TeamLogo(teamCode: player.teamCode, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      match == null
                          ? TextSpan(text: name)
                          : TextSpan(
                              children: [
                                TextSpan(text: name.substring(0, match.start)),
                                TextSpan(
                                  text: name.substring(match.start, match.end),
                                  style: TextStyle(
                                    color: HeroColors.of(context).accent,
                                  ),
                                ),
                                TextSpan(text: name.substring(match.end)),
                              ],
                            ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: nameStyle,
                    ),
                    Text(
                      player.listSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textFaint,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
