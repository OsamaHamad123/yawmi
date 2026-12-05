import '../../../../core/l10n/strings_ar.dart';
import '../../domain/milestone_detector.dart';

/// The calm line + its quiet follow-up for each milestone.
abstract final class MilestoneTexts {
  static String title(MilestoneId id) => switch (id) {
    MilestoneId.fajrWeek => MilestoneStrings.fajrWeek,
    MilestoneId.prayersWeek => MilestoneStrings.prayersWeek,
    MilestoneId.quran30 => MilestoneStrings.quran30,
    MilestoneId.gymWeek => MilestoneStrings.gymWeek,
    MilestoneId.gymChain7 => MilestoneStrings.gymChain7,
    MilestoneId.moneyMonth => MilestoneStrings.moneyMonth,
    MilestoneId.logged30 => MilestoneStrings.logged30,
  };

  static String subtitle(MilestoneId id) => switch (id) {
    MilestoneId.fajrWeek => MilestoneStrings.fajrWeekSub,
    MilestoneId.prayersWeek => MilestoneStrings.prayersWeekSub,
    MilestoneId.quran30 => MilestoneStrings.quran30Sub,
    MilestoneId.gymWeek => MilestoneStrings.gymWeekSub,
    MilestoneId.gymChain7 => MilestoneStrings.gymChain7Sub,
    MilestoneId.moneyMonth => MilestoneStrings.moneyMonthSub,
    MilestoneId.logged30 => MilestoneStrings.logged30Sub,
  };
}
