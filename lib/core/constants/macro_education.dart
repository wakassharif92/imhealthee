/// Which macro (or calories) a breakdown/education block is about.
enum MacroType { calories, protein, carbs, fat }

extension MacroTypeLabel on MacroType {
  String get label {
    switch (this) {
      case MacroType.calories:
        return 'Calories';
      case MacroType.protein:
        return 'Protein';
      case MacroType.carbs:
        return 'Carbs';
      case MacroType.fat:
        return 'Fat';
    }
  }

  String get unit => this == MacroType.calories ? 'kcal' : 'g';
}

/// Fixed, hand-written nutrition education per macro — deliberately static
/// (not AI-generated) so it's instant, free, and consistently accurate
/// rather than re-generated (and potentially vague) on every tap.
class MacroEducationContent {
  const MacroEducationContent({
    required this.bodyRole,
    required this.benefitOfAdequate,
    required this.excessRisk,
    required this.deficiencyRisk,
  });

  /// What this macro actually does in the body.
  final String bodyRole;

  /// What you gain from consistently hitting a healthy amount.
  final String benefitOfAdequate;

  /// What can go wrong from regularly eating too much.
  final String excessRisk;

  /// What can go wrong from regularly eating too little.
  final String deficiencyRisk;
}

class MacroEducation {
  const MacroEducation._();

  static const Map<MacroType, MacroEducationContent> content = {
    MacroType.calories: MacroEducationContent(
      bodyRole:
          'Calories are your total daily energy budget — everything your body '
          'burns for breathing, digestion, movement, and repair comes from this '
          'number, regardless of which macro it came from.',
      benefitOfAdequate:
          'Staying close to your target keeps your metabolism stable, your '
          'energy consistent through the day, and makes it easier for your '
          'body to hold on to muscle while managing weight.',
      excessRisk:
          'A regular surplus — eating more than your body burns, day after '
          'day — is stored as body fat over time and raises the risk of '
          'weight gain, high blood pressure, and metabolic issues.',
      deficiencyRisk:
          'A regular deficit causes weight loss, but too large or too '
          'frequent a shortfall leads to fatigue, muscle loss, nutrient '
          'gaps, a slowed metabolism, and difficulty concentrating.',
    ),
    MacroType.protein: MacroEducationContent(
      bodyRole:
          'Protein builds and repairs muscle tissue, produces the enzymes and '
          'hormones your body runs on, supports your immune system, and keeps '
          'you feeling fuller for longer after a meal.',
      benefitOfAdequate:
          'Enough protein means faster recovery after exercise or daily '
          'exertion, steadier energy, better appetite control, and stronger '
          'hair, skin, and nails over time.',
      excessRisk:
          'For most healthy people, extra protein is simply used for energy '
          'or stored — it is not automatically harmful. But sustained very '
          'high intake can add strain for anyone with existing kidney issues, '
          'and it often crowds out fiber-rich carbs and vegetables, which can '
          'affect digestion.',
      deficiencyRisk:
          'Too little protein leads to muscle loss, slower wound healing, a '
          'weaker immune system, persistent fatigue, and thinning hair — the '
          'body starts breaking down its own muscle to get what it needs.',
    ),
    MacroType.carbs: MacroEducationContent(
      bodyRole:
          'Carbs are your body and brain\'s fastest, preferred source of '
          'energy — they get broken down into glucose, which your muscles '
          'and brain run on directly.',
      benefitOfAdequate:
          'The right amount gives you steady energy and clear focus, and it '
          'spares your protein intake from being burned for fuel instead of '
          'being used for muscle repair.',
      excessRisk:
          'Eating more carbs than your body actually uses — especially with '
          'low physical activity — means your body has to release insulin '
          'repeatedly, over and over, to pull that extra sugar out of your '
          'blood. Doing this too often can wear down how well your body '
          'responds to insulin over time (insulin resistance), cause blood '
          'sugar spikes and crashes, and raise your risk of weight gain and '
          'type 2 diabetes.',
      deficiencyRisk:
          'Too few carbs commonly causes low energy, brain fog, irritability, '
          'and poor workout performance — and if it continues, your body '
          'starts breaking down muscle protein for fuel instead.',
    ),
    MacroType.fat: MacroEducationContent(
      bodyRole:
          'Fat is essential for producing hormones, absorbing vitamins A, D, '
          'E, and K, protecting your organs, and keeping cell membranes '
          'healthy throughout your body.',
      benefitOfAdequate:
          'Getting enough supports hormonal balance, healthy skin, proper '
          'vitamin absorption, and long-lasting, steady energy.',
      excessRisk:
          'Regularly eating more fat than you burn adds up as stored body '
          'fat, and a diet heavy in saturated or trans fats specifically '
          'raises cholesterol and long-term heart disease risk.',
      deficiencyRisk:
          'Too little fat can throw off hormone production, block your body '
          'from absorbing fat-soluble vitamins properly, and lead to dry '
          'skin, brittle hair, and persistently low energy.',
    ),
  };
}

enum MacroLevel { high, low, onTrack }

/// Simple, rule-based (not AI) assessment of today's actual vs target —
/// deliberately conservative bands so a small, normal variation doesn't get
/// flagged as "high" or "low".
class MacroAssessment {
  const MacroAssessment({
    required this.level,
    required this.summary,
    required this.suggestion,
  });

  final MacroLevel level;
  final String summary;
  final String suggestion;

  factory MacroAssessment.forMacro(
    MacroType macro, {
    required int actual,
    required int target,
  }) {
    if (target <= 0) {
      return const MacroAssessment(
        level: MacroLevel.onTrack,
        summary: 'No target set yet for this profile.',
        suggestion:
            'Set up your nutrition goal in profile settings to get a '
            'personalized target and suggestions here.',
      );
    }

    final ratio = actual / target;
    final unit = macro.unit;
    if (ratio > 1.15) {
      final over = actual - target;
      return MacroAssessment(
        level: MacroLevel.high,
        summary:
            '${macro.label} is $over$unit above your $target$unit target today.',
        suggestion: _highSuggestion(macro),
      );
    }
    if (ratio < 0.85) {
      final under = target - actual;
      return MacroAssessment(
        level: MacroLevel.low,
        summary:
            '${macro.label} is $under$unit below your $target$unit target today.',
        suggestion: _lowSuggestion(macro),
      );
    }
    return MacroAssessment(
      level: MacroLevel.onTrack,
      summary: '${macro.label} is on track with your $target$unit target today.',
      suggestion: _onTrackSuggestion(macro),
    );
  }

  static String _highSuggestion(MacroType macro) {
    switch (macro) {
      case MacroType.calories:
        return 'Consider a lighter next meal, or add some extra movement '
            'today to balance today\'s intake.';
      case MacroType.protein:
        return 'You are well covered on protein today — no need to add '
            'more; balance your next meal with vegetables and whole grains '
            'instead.';
      case MacroType.carbs:
        return 'Try pairing your next meal with some movement (even a short '
            'walk) so your body can put this extra energy to use instead of '
            'storing it, and lean toward protein or vegetables for your '
            'next meal.';
      case MacroType.fat:
        return 'Choose a lower-fat option for your next meal — lean protein, '
            'vegetables, or whole grains — to bring today\'s average back down.';
    }
  }

  static String _lowSuggestion(MacroType macro) {
    switch (macro) {
      case MacroType.calories:
        return 'Add a balanced snack or meal today so you don\'t end the day '
            'in too large a deficit.';
      case MacroType.protein:
        return 'Add a protein-rich food to your next meal — eggs, chicken, '
            'fish, dairy, lentils, or a protein shake all work well.';
      case MacroType.carbs:
        return 'Add some whole-grain carbs — rice, oats, whole wheat bread, '
            'or fruit — to keep your energy steady for the rest of the day.';
      case MacroType.fat:
        return 'Add a healthy fat source — nuts, olive oil, avocado, or fish '
            '— your body needs this for hormones and vitamin absorption.';
    }
  }

  static String _onTrackSuggestion(MacroType macro) {
    switch (macro) {
      case MacroType.calories:
        return 'Keep this pace — you\'re on track for today.';
      case MacroType.protein:
        return 'Nice and steady — keep spreading protein across your meals '
            'like this.';
      case MacroType.carbs:
        return 'Good balance — this level supports your energy without '
            'overloading it.';
      case MacroType.fat:
        return 'This is a healthy range — no change needed today.';
    }
  }
}
