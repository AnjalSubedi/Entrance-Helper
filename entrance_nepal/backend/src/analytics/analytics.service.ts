import { Injectable, BadRequestException } from '@nestjs/common';
import { SupabaseService } from '../database/supabase.service';

@Injectable()
export class AnalyticsService {
  constructor(private readonly supabaseService: SupabaseService) {}

  private getClient() {
    return this.supabaseService.getClient();
  }

  async getMyAnalytics(userId: string) {
    // 1. Fetch all completed sessions for this user with test info
    const { data: sessions, error } = await this.getClient()
      .from('test_sessions')
      .select('*, tests(*)')
      .eq('user_id', userId)
      .eq('status', 'COMPLETED')
      .order('submitted_at', { ascending: true });

    if (error) {
      throw new BadRequestException('Failed to fetch sessions for analytics');
    }

    if (!sessions || sessions.length === 0) {
      return {
        totalTests: 0,
        averageScore: 0.0,
        scoreHistory: [],
        subjectAccuracy: {
          Physics: { correct: 0, wrong: 0, skipped: 0, accuracy: 0.0 },
          Chemistry: { correct: 0, wrong: 0, skipped: 0, accuracy: 0.0 },
          Maths: { correct: 0, wrong: 0, skipped: 0, accuracy: 0.0 },
          English: { correct: 0, wrong: 0, skipped: 0, accuracy: 0.0 },
        },
        avgTimePerQuestion: 0,
        platformAvgTimePerQuestion: 50.0,
        weakTopics: [],
        percentileRank: 0.0,
      };
    }

    const totalTests = sessions.length;
    let sumScore = 0;
    const scoreHistory: any[] = [];
    let totalAttemptedQuestions = 0;
    let totalSpentMilliseconds = 0;

    // Subject breakdown aggregations
    const subjects = {
      Physics: { correct: 0, wrong: 0, skipped: 0 },
      Chemistry: { correct: 0, wrong: 0, skipped: 0 },
      Maths: { correct: 0, wrong: 0, skipped: 0 },
      English: { correct: 0, wrong: 0, skipped: 0 },
    };

    // Chapter wrong counters to find weak topics
    // Format: { "Maths:Calculus": { subject, chapter, wrong: 0, total: 0 } }
    const chapterStats: { [key: string]: { subject: string; chapter: string; wrong: number; total: number } } = {};

    for (const session of sessions) {
      sumScore += session.score || 0;
      scoreHistory.push({
        date: session.submitted_at,
        score: session.score,
        examType: session.tests.exam_type,
        testTitle: session.tests.title,
      });

      // Calculate time spent
      const start = new Date(session.started_at).getTime();
      const end = new Date(session.submitted_at).getTime();
      const spent = end - start;
      totalSpentMilliseconds += spent;

      // Fetch questions associated with this test to grade responses for analytics
      const { data: questions } = await this.getClient()
        .from('questions')
        .select('id, subject, chapter, answer_index')
        .eq('test_id', session.test_id);

      if (questions) {
        const responses = session.responses || {};
        totalAttemptedQuestions += Object.keys(responses).length;

        questions.forEach((q) => {
          const selected = responses[q.id];
          const sub = q.subject;
          const chapter = q.chapter;

          if (!subjects[sub]) return;

          const key = `${sub}:${chapter}`;
          if (!chapterStats[key]) {
            chapterStats[key] = { subject: sub, chapter, wrong: 0, total: 0 };
          }
          chapterStats[key].total++;

          if (selected === null || selected === undefined) {
            subjects[sub].skipped++;
          } else if (selected === q.answer_index) {
            subjects[sub].correct++;
          } else {
            subjects[sub].wrong++;
            chapterStats[key].wrong++;
          }
        });
      }
    }

    const averageScore = parseFloat((sumScore / totalTests).toFixed(2));

    // Calculate subject accuracies
    const subjectAccuracy = {};
    Object.keys(subjects).forEach((sub) => {
      const s = subjects[sub];
      const total = s.correct + s.wrong;
      const accuracy = total > 0 ? (s.correct / total) * 100 : 0.0;
      subjectAccuracy[sub] = {
        correct: s.correct,
        wrong: s.wrong,
        skipped: s.skipped,
        accuracy: parseFloat(accuracy.toFixed(2)),
      };
    });

    // Average time per question in seconds
    const avgTimePerQuestion = totalAttemptedQuestions > 0 
      ? parseFloat(((totalSpentMilliseconds / 1000) / totalAttemptedQuestions).toFixed(1))
      : 0;

    // Filter chapters with >40% wrong rate to list as weak topics
    const weakTopics = Object.values(chapterStats)
      .filter((stat) => stat.wrong > 0 && stat.wrong / stat.total > 0.4)
      .map((stat) => ({
        subject: stat.subject,
        chapter: stat.chapter,
        wrongCount: stat.wrong,
      }))
      .sort((a, b) => b.wrongCount - a.wrongCount)
      .slice(0, 5); // top 5 weak topics

    // Get latest completed session percentile
    const latestSession = sessions[sessions.length - 1];
    const { data: allSessions } = await this.getClient()
      .from('test_sessions')
      .select('score')
      .eq('test_id', latestSession.test_id)
      .eq('status', 'COMPLETED');

    let percentileRank = 100.0;
    if (allSessions && allSessions.length > 1) {
      const lowerCount = allSessions.filter((s) => (s.score || 0) <= (latestSession.score || 0)).length;
      percentileRank = parseFloat(((lowerCount / allSessions.length) * 100).toFixed(1));
    }

    return {
      totalTests,
      averageScore,
      scoreHistory,
      subjectAccuracy,
      avgTimePerQuestion,
      platformAvgTimePerQuestion: 52.5, // Mock baseline platform stat
      weakTopics,
      percentileRank,
    };
  }
}
