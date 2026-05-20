import { Injectable, BadRequestException, NotFoundException, UnauthorizedException } from '@nestjs/common';
import { SupabaseService } from '../database/supabase.service';
import { WalletService } from '../wallet/wallet.service';

@Injectable()
export class ExamService {
  constructor(
    private readonly supabaseService: SupabaseService,
    private readonly walletService: WalletService,
  ) {}

  private getClient() {
    return this.supabaseService.getClient();
  }

  async getTests(examType: 'IOE' | 'KU', page = 1, limit = 10) {
    const from = (page - 1) * limit;
    const to = from + limit - 1;

    // Fetch tests
    const { data: tests, error, count } = await this.getClient()
      .from('tests')
      .select('*, questions(count)', { count: 'exact' })
      .eq('exam_type', examType)
      .order('created_at', { ascending: false })
      .range(from, to);

    if (error) {
      throw new BadRequestException('Failed to fetch tests');
    }

    return {
      tests: (tests || []).map((t) => ({
        id: t.id,
        title: t.title,
        examType: t.exam_type,
        durationMinutes: t.duration_mins,
        isFree: t.is_free,
        isMock: t.is_mock,
        questionCount: t.questions?.[0]?.count || 0,
      })),
      total: count || 0,
      page,
      limit,
    };
  }

  async getTestQuestions(testId: string) {
    // Return all questions for the test in a single paginated/fetch request
    // NEVER leak answer_index to client before submission!
    const { data: questions, error } = await this.getClient()
      .from('questions')
      .select('id, subject, chapter, difficulty, year, question_text, option_a, option_b, option_c, option_d')
      .eq('test_id', testId);

    if (error || !questions) {
      throw new NotFoundException('Questions not found for this test');
    }

    return questions;
  }

  async startSession(userId: string, testId: string) {
    // Get test info
    const { data: test, error: testError } = await this.getClient()
      .from('tests')
      .select('*')
      .eq('id', testId)
      .single();

    if (testError || !test) {
      throw new NotFoundException('Test not found');
    }

    // Deduct credit if test is not free
    if (!test.is_free) {
      await this.walletService.deductCredit(userId, test.exam_type);
    }

    const startedAt = new Date();
    const endsAt = new Date(startedAt.getTime() + test.duration_mins * 60 * 1000);

    // Create session
    const { data: session, error: sessionError } = await this.getClient()
      .from('test_sessions')
      .insert({
        user_id: userId,
        test_id: testId,
        started_at: startedAt.toISOString(),
        ends_at: endsAt.toISOString(),
        status: 'ACTIVE',
        responses: {},
      })
      .select()
      .single();

    if (sessionError || !session) {
      throw new BadRequestException('Failed to start test session');
    }

    // Load questions (excluding answer_index)
    const questions = await this.getTestQuestions(testId);

    return {
      sessionId: session.id,
      endsAt: session.ends_at,
      questions,
    };
  }

  async saveAnswer(userId: string, sessionId: string, questionId: string, selectedIndex: number | null) {
    // Verify session belongs to user and is ACTIVE
    const { data: session, error } = await this.getClient()
      .from('test_sessions')
      .select('*')
      .eq('id', sessionId)
      .eq('user_id', userId)
      .single();

    if (error || !session) {
      throw new NotFoundException('Session not found');
    }

    if (session.status !== 'ACTIVE') {
      throw new BadRequestException('Session is no longer active');
    }

    // Check if session has expired
    if (new Date(session.ends_at).getTime() < Date.now()) {
      await this.submitSessionInternal(session);
      throw new BadRequestException('Time has expired for this exam session');
    }

    // Update JSONB responses
    const currentResponses = session.responses || {};
    if (selectedIndex === null) {
      delete currentResponses[questionId];
    } else {
      currentResponses[questionId] = selectedIndex;
    }

    await this.getClient()
      .from('test_sessions')
      .update({ responses: currentResponses })
      .eq('id', sessionId);

    return { success: true };
  }

  async submitSession(userId: string, sessionId: string) {
    const { data: session, error } = await this.getClient()
      .from('test_sessions')
      .select('*')
      .eq('id', sessionId)
      .eq('user_id', userId)
      .single();

    if (error || !session) {
      throw new NotFoundException('Session not found');
    }

    if (session.status !== 'ACTIVE') {
      throw new BadRequestException('Session is already submitted or expired');
    }

    return this.submitSessionInternal(session);
  }

  async submitSessionInternal(session: any) {
    const { data: test } = await this.getClient()
      .from('tests')
      .select('*')
      .eq('id', session.test_id)
      .single();

    // Fetch questions WITH answer_index (SERVER-SIDE ONLY)
    const { data: questions } = await this.getClient()
      .from('questions')
      .select('*')
      .eq('test_id', session.test_id);

    const responses = session.responses || {};

    let finalScore = 0;
    if (test.exam_type === 'IOE') {
      finalScore = this.scoreIOE(responses, questions);
    } else if (test.exam_type === 'KU') {
      finalScore = this.scoreKU(responses, questions);
    }

    // Compute subject breakdown
    const subjectBreakdown = this.computeBreakdown(responses, questions);

    // Update session status in DB
    const submittedAt = new Date().toISOString();
    await this.getClient()
      .from('test_sessions')
      .update({
        status: 'COMPLETED',
        submitted_at: submittedAt,
        score: finalScore,
      })
      .eq('id', session.id);

    // Compute percentile rank vs all completed sessions for this test
    const percentileRank = await this.computePercentile(session.test_id, finalScore);

    return {
      score: finalScore,
      maxScore: 100,
      subjectBreakdown,
      percentileRank,
      sessionId: session.id,
    };
  }

  scoreIOE(responses: any, questions: any[]): number {
    let score = 0;
    questions.forEach((q) => {
      const selected = responses[q.id];
      if (selected === null || selected === undefined) {
        score += 0; // Unattempted
      } else if (selected === q.answer_index) {
        score += 1; // Correct
      } else {
        score -= 0.25; // Wrong (negative marking)
      }
    });
    return Math.max(0, score); // Floor at 0
  }

  scoreKU(responses: any, questions: any[]): number {
    let score = 0;
    questions.forEach((q) => {
      const selected = responses[q.id];
      if (selected === q.answer_index) {
        score += 1; // Correct only
      }
    });
    return score;
  }

  private computeBreakdown(responses: any, questions: any[]) {
    const breakdown = {
      Physics: { correct: 0, wrong: 0, skipped: 0, marksLost: 0 },
      Chemistry: { correct: 0, wrong: 0, skipped: 0, marksLost: 0 },
      Maths: { correct: 0, wrong: 0, skipped: 0, marksLost: 0 },
      English: { correct: 0, wrong: 0, skipped: 0, marksLost: 0 },
    };

    questions.forEach((q) => {
      const selected = responses[q.id];
      const subject = q.subject; // Physics | Chemistry | Maths | English

      if (!breakdown[subject]) return;

      if (selected === null || selected === undefined) {
        breakdown[subject].skipped++;
      } else if (selected === q.answer_index) {
        breakdown[subject].correct++;
      } else {
        breakdown[subject].wrong++;
        breakdown[subject].marksLost += 0.25;
      }
    });

    return breakdown;
  }

  private async computePercentile(testId: string, currentScore: number): Promise<number> {
    const { data: allSessions } = await this.getClient()
      .from('test_sessions')
      .select('score')
      .eq('test_id', testId)
      .eq('status', 'COMPLETED');

    if (!allSessions || allSessions.length <= 1) {
      return 100.0;
    }

    const totalCount = allSessions.length;
    const lowerOrEqualCount = allSessions.filter((s) => (s.score || 0) <= currentScore).length;

    const percentile = (lowerOrEqualCount / totalCount) * 100;
    return parseFloat(percentile.toFixed(2));
  }

  async getSessionResults(userId: string, sessionId: string) {
    // Load session info
    const { data: session, error } = await this.getClient()
      .from('test_sessions')
      .select('*, tests(*)')
      .eq('id', sessionId)
      .eq('user_id', userId)
      .single();

    if (error || !session) {
      throw new NotFoundException('Session not found');
    }

    if (session.status === 'ACTIVE') {
      throw new BadRequestException('Cannot inspect results of an active exam session');
    }

    // Load questions WITH answer_index and explanations (POST-SUBMISSION ONLY)
    const { data: questions } = await this.getClient()
      .from('questions')
      .select('*')
      .eq('test_id', session.test_id);

    const responses = session.responses || {};

    const questionResults = (questions || []).map((q) => {
      const selected = responses[q.id];
      const isCorrect = selected === q.answer_index;
      return {
        id: q.id,
        subject: q.subject,
        chapter: q.chapter,
        questionText: q.question_text,
        optionA: q.option_a,
        optionB: q.option_b,
        optionC: q.option_c,
        optionD: q.option_d,
        selectedAnswer: selected !== undefined ? selected : null,
        correctAnswer: q.answer_index,
        isCorrect,
        explanation: q.explanation || 'No explanation provided.',
      };
    });

    // Subject Accuracy calculations
    const breakdown = this.computeBreakdown(responses, questions || []);
    const subjectBreakdown = {};

    Object.keys(breakdown).forEach((sub) => {
      const b = breakdown[sub];
      const total = b.correct + b.wrong + b.skipped;
      const score = b.correct - b.marksLost;
      const accuracy = total > 0 ? (b.correct / (b.correct + b.wrong || 1)) * 100 : 0;

      subjectBreakdown[sub] = {
        subject: sub,
        total,
        correct: b.correct,
        wrong: b.wrong,
        skipped: b.skipped,
        score: Math.max(0, score),
        accuracy: parseFloat(accuracy.toFixed(2)),
      };
    });

    const percentileRank = await this.computePercentile(session.test_id, session.score || 0);

    return {
      sessionId: session.id,
      score: session.score,
      maxScore: 100,
      submittedAt: session.submitted_at,
      examType: session.tests.exam_type,
      testTitle: session.tests.title,
      percentileRank,
      subjectBreakdown,
      questions: questionResults,
    };
  }

  async getHistory(userId: string, page = 1, limit = 10) {
    const from = (page - 1) * limit;
    const to = from + limit - 1;

    const { data: sessions, error, count } = await this.getClient()
      .from('test_sessions')
      .select('*, tests(*)', { count: 'exact' })
      .eq('user_id', userId)
      .eq('status', 'COMPLETED')
      .order('submitted_at', { ascending: false })
      .range(from, to);

    if (error) {
      throw new BadRequestException('Failed to load exam history');
    }

    return {
      history: (sessions || []).map((s) => ({
        sessionId: s.id,
        testTitle: s.tests?.title || 'Entrance Mock Exam',
        examType: s.tests?.exam_type || 'IOE',
        score: s.score,
        date: s.submitted_at,
      })),
      total: count || 0,
      page,
      limit,
    };
  }

  async autoSubmitExpiredSessions() {
    // Find ACTIVE sessions where ends_at < now
    const { data: sessions } = await this.getClient()
      .from('test_sessions')
      .select('*')
      .eq('status', 'ACTIVE')
      .lt('ends_at', new Date().toISOString());

    if (!sessions || sessions.length === 0) {
      return;
    }

    for (const session of sessions) {
      const responseCount = Object.keys(session.responses || {}).length;
      if (responseCount === 0) {
        // Mark EXPIRED if student submitted no responses
        await this.getClient()
          .from('test_sessions')
          .update({
            status: 'EXPIRED',
            submitted_at: new Date().toISOString(),
            score: 0.0,
          })
          .eq('id', session.id);
      } else {
        // Auto-submit with scoring logic
        await this.submitSessionInternal(session);
      }
    }
  }
}
