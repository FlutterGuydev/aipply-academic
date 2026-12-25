import 'package:equatable/equatable.dart';

import '../auth/app_user.dart';
import '../core/clock.dart';
import '../core/failure.dart';
import '../core/result.dart';
import 'topics.dart';

/// Dars materiallari va video darsliklar (TZ 2.3, 3–4-band) hamda ularni
/// master tekshiruvi (TZ 2.4, 3-band).

enum ContentKind { material, video }

enum ContentStatus {
  draft,
  submitted,
  approved,
  returned,

  /// Master o'zi tuzatib qabul qildi.
  rewritten;

  /// Haftalik normaga kiradi (yuborilgan yoki qabul qilingan).
  bool get countsToQuota =>
      this == submitted || this == approved || this == rewritten;

  /// Kutubxonaga tushadi.
  bool get accepted => this == approved || this == rewritten;

  /// Muallif tahrirlay oladi.
  bool get editable => this == draft || this == returned;
}

/// Andragogika qoidalari — master tekshiruv ro'yxati.
enum AndragogyCriterion {
  clearGoal,
  realLifeTask,
  learnerExperience,
  practiceOverTheory,
  shortBlocks,
  selfCheck,
}

enum ContentReviewOutcome { approve, returnForRework, rewrite }

enum ContentRule {
  /// Material va videoni faqat "O'qituvchi" etapidagi ustoz tayyorlaydi.
  notProducer,

  /// Bu mavzu shu hafta ustozga berilmagan.
  topicNotAssigned,

  /// Shu hafta shu mavzuda shu turdagi ish allaqachon bor.
  duplicateTopic,

  /// Yuborilgan yoki qabul qilingan ishni tahrirlab bo'lmaydi.
  notEditable,

  /// Faqat yuborilgan ish tekshiriladi.
  notSubmitted,

  /// Tekshirish huquqi yo'q (master yoki metodist emas).
  notReviewer,

  /// O'z ishini o'zi tekshirmaydi.
  ownItem,

  /// Qabul qilish uchun barcha andragogika mezonlari bajarilgan bo'lishi kerak.
  criteriaIncomplete,

  /// Faqat muallif.
  notOwner,

  /// Mavzu taqsimotini o'zgartirish huquqi yo'q.
  notTopicManager,
}

final class ContentReview extends Equatable {
  const ContentReview({
    required this.reviewerId,
    required this.reviewerName,
    required this.at,
    required this.outcome,
    required this.met,
    required this.comment,
  });

  final String reviewerId;
  final String reviewerName;
  final DateTime at;
  final ContentReviewOutcome outcome;
  final Set<AndragogyCriterion> met;
  final String comment;

  @override
  List<Object?> get props => [
    reviewerId,
    reviewerName,
    at,
    outcome,
    met,
    comment,
  ];
}

final class ContentItem extends Equatable {
  const ContentItem({
    required this.id,
    required this.kind,
    required this.authorId,
    required this.authorName,
    required this.topic,
    required this.title,
    required this.summary,
    required this.link,
    required this.weekStart,
    required this.status,
    required this.updatedAt,
    this.durationMinutes,
    this.submittedAt,
    this.reviews = const [],
  });

  final String id;
  final ContentKind kind;
  final String authorId;
  final String authorName;
  final ContentTopic topic;
  final String title;

  /// Qisqa mazmun: andragogikaga qanday bog'langani.
  final String summary;

  /// Hujjat yoki video havolasi.
  final String link;

  /// Faqat video uchun: 5–10 daqiqa.
  final int? durationMinutes;
  final DateTime weekStart;
  final ContentStatus status;
  final DateTime updatedAt;
  final DateTime? submittedAt;
  final List<ContentReview> reviews;

  ContentReview? get lastReview => reviews.lastOrNull;

  DateTime get deadline => contentWeekDeadline(weekStart);

  /// Muddatdan keyin yuborilgan.
  bool get late => submittedAt != null && submittedAt!.isAfter(deadline);

  ContentItem copyWith({
    ContentTopic? topic,
    String? title,
    String? summary,
    String? link,
    int? Function()? durationMinutes,
    ContentStatus? status,
    DateTime? updatedAt,
    DateTime? submittedAt,
    List<ContentReview>? reviews,
  }) => ContentItem(
    id: id,
    kind: kind,
    authorId: authorId,
    authorName: authorName,
    topic: topic ?? this.topic,
    title: title ?? this.title,
    summary: summary ?? this.summary,
    link: link ?? this.link,
    durationMinutes: durationMinutes == null
        ? this.durationMinutes
        : durationMinutes(),
    weekStart: weekStart,
    status: status ?? this.status,
    updatedAt: updatedAt ?? this.updatedAt,
    submittedAt: submittedAt ?? this.submittedAt,
    reviews: reviews ?? this.reviews,
  );

  @override
  List<Object?> get props => [
    id,
    kind,
    authorId,
    authorName,
    topic,
    title,
    summary,
    link,
    durationMinutes,
    weekStart,
    status,
    updatedAt,
    submittedAt,
    reviews,
  ];
}

/// Havola: http(s)://… va domen nuqtasi bilan.
bool isValidContentLink(String? v) {
  final t = v?.trim() ?? '';
  final uri = Uri.tryParse(t);
  return uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.host.contains('.');
}

Map<String, ValidationReason> _text(String field, String? v, int min) {
  final t = v?.trim() ?? '';
  return {
    if (t.isEmpty)
      field: ValidationReason.empty
    else if (t.length < min)
      field: ValidationReason.tooShort,
  };
}

/// Yangi yoki tahrirlanayotgan material/video ([id] — tahrirda).
final class ContentDraft extends Equatable {
  const ContentDraft({
    required this.kind,
    this.id,
    this.topic,
    this.title = '',
    this.summary = '',
    this.link = '',
    this.durationMinutes,
  });

  final String? id;
  final ContentKind kind;
  final ContentTopic? topic;
  final String title;
  final String summary;
  final String link;
  final int? durationMinutes;

  Map<String, ValidationReason> validate() => {
    if (topic == null) SaveContentItem.topicField: ValidationReason.empty,
    ..._text(SaveContentItem.titleField, title, SaveContentItem.titleMin),
    ..._text(SaveContentItem.summaryField, summary, SaveContentItem.summaryMin),
    if (link.trim().isEmpty)
      SaveContentItem.linkField: ValidationReason.empty
    else if (!isValidContentLink(link))
      SaveContentItem.linkField: ValidationReason.invalidFormat,
    if (kind == ContentKind.video)
      if (durationMinutes == null)
        SaveContentItem.durationField: ValidationReason.empty
      else if (durationMinutes! < SaveContentItem.videoMinMinutes ||
          durationMinutes! > SaveContentItem.videoMaxMinutes)
        SaveContentItem.durationField: ValidationReason.invalidFormat,
  };

  @override
  List<Object?> get props => [
    id,
    kind,
    topic,
    title,
    summary,
    link,
    durationMinutes,
  ];
}

/// Tekshiruv natijasi. [rewrite] da master yangi mazmun/havola beradi.
final class ContentReviewInput extends Equatable {
  const ContentReviewInput({
    required this.outcome,
    this.met = const {},
    this.comment = '',
    this.summary,
    this.link,
  });

  final ContentReviewOutcome outcome;
  final Set<AndragogyCriterion> met;
  final String comment;
  final String? summary;
  final String? link;

  @override
  List<Object?> get props => [outcome, met, comment, summary, link];
}

/// Haftalik norma: 3 material, 3 video.
final class ContentQuota extends Equatable {
  const ContentQuota({
    required this.kind,
    required this.done,
    this.required = 3,
  });

  final ContentKind kind;
  final int done;
  final int required;

  bool get met => done >= required;
  double get progress => required == 0 ? 1 : (done / required).clamp(0, 1);

  @override
  List<Object?> get props => [kind, done, required];
}

/// Bir haftalik holat: kimga qaysi mavzular, kim nimani topshirdi.
final class ContentWeek extends Equatable {
  const ContentWeek({
    required this.weekStart,
    required this.now,
    required this.producers,
    required this.topics,
    required this.overridden,
    required this.items,
  });

  final DateTime weekStart;
  final DateTime now;
  final List<ContentPerson> producers;
  final Map<String, List<ContentTopic>> topics;

  /// Admin qo'lda o'zgartirgan ustozlar.
  final Set<String> overridden;

  /// Shu haftaning barcha ishlari.
  final List<ContentItem> items;

  DateTime get deadline => contentWeekDeadline(weekStart);

  List<ContentItem> of(String teacherId) =>
      items.where((i) => i.authorId == teacherId).toList();

  ContentQuota quota(String teacherId, ContentKind kind) => ContentQuota(
    kind: kind,
    done: items
        .where(
          (i) =>
              i.authorId == teacherId &&
              i.kind == kind &&
              i.status.countsToQuota,
        )
        .length,
  );

  Map<ContentTopic, int> get coverage => TopicAllocator.coverage(topics);

  /// Normani bajarmagan ustozlar soni (material yoki video).
  int get behind => producers
      .where(
        (p) =>
            !quota(p.id, ContentKind.material).met ||
            !quota(p.id, ContentKind.video).met,
      )
      .length;

  @override
  List<Object?> get props => [
    weekStart,
    now,
    producers,
    topics,
    overridden,
    items,
  ];
}

abstract interface class ContentRepository {
  /// Material/video tayyorlaydigan ustozlar ("O'qituvchi" etapi, faol).
  Future<Result<List<ContentPerson>>> producers();

  /// Admin qo'lda bergan mavzular: ustoz id → mavzular.
  Future<Result<Map<String, List<ContentTopic>>>> topicOverrides(
    DateTime weekStart,
  );

  Future<Result<List<ContentItem>>> items();

  Future<Result<ContentItem>> save(
    ContentDraft draft,
    DateTime weekStart, {
    required AppUser by,
  });

  Future<Result<ContentItem>> submit(String id, {required AppUser by});

  Future<Result<ContentItem>> review(
    String id,
    ContentReviewInput input, {
    required AppUser by,
  });

  Future<Result<void>> setTopics(
    String teacherId,
    DateTime weekStart,
    List<ContentTopic> topics, {
    required AppUser by,
  });
}

Future<Result<ContentWeek>> _loadWeek(
  ContentRepository repo,
  DateTime weekStart,
  DateTime now,
) async {
  final week = contentWeekOf(weekStart);
  // Uchala so'rov bir vaqtda.
  final (producers, overrides, items) = await (
    repo.producers(),
    repo.topicOverrides(week),
    repo.items(),
  ).wait;
  if (producers.failureOrNull case final f?) return Result.err(f);
  if (overrides.failureOrNull case final f?) return Result.err(f);
  if (items.failureOrNull case final f?) return Result.err(f);
  final people = producers.valueOrNull!;
  final o = overrides.valueOrNull!;
  return Result.ok(
    ContentWeek(
      weekStart: week,
      now: now,
      producers: people,
      topics: TopicAllocator.allocate(
        people.map((p) => p.id),
        week,
        overrides: o,
      ),
      overridden: o.keys.toSet(),
      items: [
        for (final i in items.valueOrNull!)
          if (i.weekStart == week) i,
      ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)),
    ),
  );
}

/// Admin: haftalik taqsimot va topshirishlar.
final class GetContentWeek {
  const GetContentWeek(this._repo, this._clock);
  final ContentRepository _repo;
  final Clock _clock;

  Future<Result<ContentWeek>> call([DateTime? weekStart]) {
    final now = _clock.now();
    return _loadWeek(_repo, weekStart ?? now, now);
  }
}

/// Ustoz ilovasi: o'z mavzulari, normasi, ishlari va (master bo'lsa)
/// tekshiruv navbati.
final class MyContent extends Equatable {
  const MyContent({
    required this.week,
    required this.topics,
    required this.mine,
    required this.history,
    required this.producer,
    required this.reviewQueue,
  });

  final ContentWeek week;

  /// Shu hafta menga berilgan mavzular (ishlab chiqaruvchi bo'lmasa — bo'sh).
  final List<ContentTopic> topics;

  /// Shu haftadagi ishlarim.
  final List<ContentItem> mine;

  /// Barcha ishlarim (yangisi birinchi).
  final List<ContentItem> history;
  final bool producer;

  /// null — tekshirish huquqi yo'q.
  final List<ContentItem>? reviewQueue;

  ContentQuota get materials => ContentQuota(
    kind: ContentKind.material,
    done: mine
        .where((i) => i.kind == ContentKind.material && i.status.countsToQuota)
        .length,
  );

  ContentQuota get videos => ContentQuota(
    kind: ContentKind.video,
    done: mine
        .where((i) => i.kind == ContentKind.video && i.status.countsToQuota)
        .length,
  );

  /// Qaytarilgan — tuzatish kerak.
  int get returned =>
      mine.where((i) => i.status == ContentStatus.returned).length;

  @override
  List<Object?> get props => [
    week,
    topics,
    mine,
    history,
    producer,
    reviewQueue,
  ];
}

final class GetMyContent {
  const GetMyContent(this._repo, this._clock);
  final ContentRepository _repo;
  final Clock _clock;

  Future<Result<MyContent>> call(AppUser me) async {
    final now = _clock.now();
    final (w, itemsR) = await (_loadWeek(_repo, now, now), _repo.items()).wait;
    if (w.failureOrNull case final f?) return Result.err(f);
    final week = w.valueOrNull!;
    final all = itemsR.valueOrNull ?? const <ContentItem>[];
    final history = [
      for (final i in all)
        if (i.authorId == me.id) i,
    ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return Result.ok(
      MyContent(
        week: week,
        topics: week.topics[me.id] ?? const [],
        mine: week.of(me.id),
        history: history,
        producer: ContentAccess.producesContent(me),
        reviewQueue: ContentAccess.reviewsContent(me)
            ? reviewQueueOf(all, me)
            : null,
      ),
    );
  }
}

/// Yuborilgan, boshqalarga tegishli ishlar — eskisi birinchi.
List<ContentItem> reviewQueueOf(Iterable<ContentItem> all, AppUser me) => [
  for (final i in all)
    if (i.status == ContentStatus.submitted && i.authorId != me.id) i,
]..sort((a, b) => a.submittedAt!.compareTo(b.submittedAt!));

final class GetContentReviewQueue {
  const GetContentReviewQueue(this._repo);
  final ContentRepository _repo;

  Future<Result<List<ContentItem>>> call(AppUser me) async {
    if (!ContentAccess.reviewsContent(me)) {
      return const Result.err(RuleFailure(ContentRule.notReviewer));
    }
    return (await _repo.items()).map((all) => reviewQueueOf(all, me));
  }
}

/// "Video darsliklar" kutubxonasi: qabul qilingan videolar.
final class GetVideoLibrary {
  const GetVideoLibrary(this._repo);
  final ContentRepository _repo;

  Future<Result<List<ContentItem>>> call({
    ContentTopic? topic,
    String? authorId,
  }) async => (await _repo.items()).map(
    (all) => [
      for (final i in all)
        if (i.kind == ContentKind.video &&
            i.status.accepted &&
            (topic == null || i.topic == topic) &&
            (authorId == null || i.authorId == authorId))
          i,
    ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)),
  );
}

/// Material/video qoralamasini saqlash (yangi yoki tahrir).
final class SaveContentItem {
  const SaveContentItem(this._repo, this._clock);
  final ContentRepository _repo;
  final Clock _clock;

  static const topicField = 'content.topic';
  static const titleField = 'content.title';
  static const summaryField = 'content.summary';
  static const linkField = 'content.link';
  static const durationField = 'content.duration';
  static const titleMin = 5;
  static const summaryMin = 30;
  static const videoMinMinutes = 5;
  static const videoMaxMinutes = 10;

  Future<Result<ContentItem>> call(
    ContentDraft draft, {
    required AppUser by,
  }) async {
    if (!ContentAccess.producesContent(by)) {
      return const Result.err(RuleFailure(ContentRule.notProducer));
    }
    final errors = draft.validate();
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));

    final now = _clock.now();
    final w = await _loadWeek(_repo, now, now);
    if (w.failureOrNull case final f?) return Result.err(f);
    final week = w.valueOrNull!;

    final existing = draft.id == null
        ? null
        : week.items.where((i) => i.id == draft.id).firstOrNull;
    if (draft.id != null) {
      if (existing == null) return const Result.err(NotFoundFailure());
      if (existing.authorId != by.id) {
        return const Result.err(RuleFailure(ContentRule.notOwner));
      }
      if (!existing.status.editable) {
        return const Result.err(RuleFailure(ContentRule.notEditable));
      }
    }
    if (!(week.topics[by.id] ?? const []).contains(draft.topic)) {
      return const Result.err(RuleFailure(ContentRule.topicNotAssigned));
    }
    final duplicate = week.items.any(
      (i) =>
          i.authorId == by.id &&
          i.kind == draft.kind &&
          i.topic == draft.topic &&
          i.id != draft.id,
    );
    if (duplicate) {
      return const Result.err(RuleFailure(ContentRule.duplicateTopic));
    }
    return _repo.save(draft, week.weekStart, by: by);
  }
}

final class SubmitContentItem {
  const SubmitContentItem(this._repo);
  final ContentRepository _repo;

  Future<Result<ContentItem>> call(String id, {required AppUser by}) async {
    final all = await _repo.items();
    if (all.failureOrNull case final f?) return Result.err(f);
    final item = all.valueOrNull!.where((i) => i.id == id).firstOrNull;
    if (item == null) return const Result.err(NotFoundFailure());
    if (item.authorId != by.id) {
      return const Result.err(RuleFailure(ContentRule.notOwner));
    }
    if (!item.status.editable) {
      return const Result.err(RuleFailure(ContentRule.notEditable));
    }
    return _repo.submit(id, by: by);
  }
}

final class ReviewContentItem {
  const ReviewContentItem(this._repo);
  final ContentRepository _repo;

  static const commentField = 'content.reviewComment';
  static const summaryField = 'content.reviewSummary';
  static const linkField = 'content.reviewLink';
  static const commentMin = 20;

  Future<Result<ContentItem>> call(
    String id,
    ContentReviewInput input, {
    required AppUser by,
  }) async {
    if (!ContentAccess.reviewsContent(by)) {
      return const Result.err(RuleFailure(ContentRule.notReviewer));
    }
    final all = await _repo.items();
    if (all.failureOrNull case final f?) return Result.err(f);
    final item = all.valueOrNull!.where((i) => i.id == id).firstOrNull;
    if (item == null) return const Result.err(NotFoundFailure());
    if (item.authorId == by.id) {
      return const Result.err(RuleFailure(ContentRule.ownItem));
    }
    if (item.status != ContentStatus.submitted) {
      return const Result.err(RuleFailure(ContentRule.notSubmitted));
    }
    final errors = <String, ValidationReason>{
      if (input.outcome != ContentReviewOutcome.approve)
        ..._text(commentField, input.comment, commentMin),
      if (input.outcome == ContentReviewOutcome.rewrite) ...{
        ..._text(summaryField, input.summary, SaveContentItem.summaryMin),
        if (!isValidContentLink(input.link))
          linkField: (input.link?.trim().isEmpty ?? true)
              ? ValidationReason.empty
              : ValidationReason.invalidFormat,
      },
    };
    if (errors.isNotEmpty) return Result.err(InvalidFormFailure(errors));
    if (input.outcome == ContentReviewOutcome.approve &&
        input.met.length < AndragogyCriterion.values.length) {
      return const Result.err(RuleFailure(ContentRule.criteriaIncomplete));
    }
    return _repo.review(id, input, by: by);
  }
}

/// Admin ustozning haftalik mavzularini qo'lda almashtiradi.
final class SetWeekTopics {
  const SetWeekTopics(this._repo, this._clock);
  final ContentRepository _repo;
  final Clock _clock;

  static const topicsField = 'content.topics';

  Future<Result<void>> call(
    String teacherId,
    List<ContentTopic> topics, {
    DateTime? weekStart,
    required AppUser by,
  }) async {
    if (!ContentAccess.managesTopics(by)) {
      return const Result.err(RuleFailure(ContentRule.notTopicManager));
    }
    if (!TopicAllocator.isValidOverride(topics)) {
      return const Result.err(
        ValidationFailure(topicsField, ValidationReason.invalidFormat),
      );
    }
    return _repo.setTopics(
      teacherId,
      contentWeekOf(weekStart ?? _clock.now()),
      topics,
      by: by,
    );
  }
}
