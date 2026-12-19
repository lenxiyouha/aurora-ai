/// The three response modes exposed by the floating toolbar.
///
/// The mode changes pacing and tone in the bundled demo engine; a production
/// backend can map the same enum to model routing, reasoning budget or search.
enum AiMode {
  spark('灵感', '轻盈、有画面感的日常回答'),
  deep('深思', '多走一步，把问题拆得更透'),
  quick('速答', '更短的等待，更直接的结论');

  const AiMode(this.label, this.description);

  final String label;
  final String description;
}
