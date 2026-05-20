import { Injectable, BadRequestException } from '@nestjs/common';
import { SupabaseService } from '../database/supabase.service';

@Injectable()
export class LeaderboardService {
  constructor(private readonly supabaseService: SupabaseService) {}

  private getClient() {
    return this.supabaseService.getClient();
  }

  async getLeaderboard(userId: string, type: 'IOE' | 'KU' | 'ALL' = 'ALL', period: 'weekly' | 'alltime' = 'alltime', page = 1) {
    const limit = 20;
    const from = (page - 1) * limit;

    let query = this.getClient()
      .from('test_sessions')
      .select('*, users(*), tests(*)')
      .eq('status', 'COMPLETED');

    // Filter by weekly period (last 7 days)
    if (period === 'weekly') {
      const sevenDaysAgo = new Date();
      sevenDaysAgo.setDate(sevenDaysAgo.getDate() - 7);
      query = query.gt('submitted_at', sevenDaysAgo.toISOString());
    }

    const { data: sessions, error } = await query;

    if (error) {
      throw new BadRequestException('Failed to fetch sessions for leaderboard');
    }

    // Process & group sessions by User
    const userStats: {
      [key: string]: {
        userId: string;
        name: string;
        sumScore: number;
        testsCount: number;
        examTypes: Set<string>;
      };
    } = {};

    sessions.forEach((s) => {
      // Filter by exam type
      if (type !== 'ALL' && s.tests.exam_type !== type) {
        return;
      }

      const uid = s.user_id;
      if (!userStats[uid]) {
        userStats[uid] = {
          userId: uid,
          name: s.users.name,
          sumScore: 0,
          testsCount: 0,
          examTypes: new Set<string>(),
        };
      }

      userStats[uid].sumScore += s.score || 0;
      userStats[uid].testsCount++;
      userStats[uid].examTypes.add(s.tests.exam_type);
    });

    // Compute average score & convert to array
    let rankings = Object.values(userStats).map((u) => {
      const avgScore = parseFloat((u.sumScore / u.testsCount).toFixed(2));
      let examTypeStr = 'BOTH';
      if (u.examTypes.size === 1) {
        examTypeStr = Array.from(u.examTypes)[0];
      }
      return {
        userId: u.userId,
        name: u.name,
        avgScore,
        testsCount: u.testsCount,
        examType: examTypeStr,
        rank: 0, // placeholder to assign later
      };
    });

    // Sort by average score descending, then testsCount descending
    rankings.sort((a, b) => {
      if (b.avgScore !== a.avgScore) {
        return b.avgScore - a.avgScore;
      }
      return b.testsCount - a.testsCount;
    });

    // Assign Ranks (handling ties cleanly)
    rankings.forEach((r, idx) => {
      r.rank = idx + 1;
    });

    // Anonymize names for ranks 4th and below
    const anonymizedRankings = rankings.map((r, idx) => {
      const rank = idx + 1;
      const isCurrentUser = r.userId === userId;
      return {
        rank,
        name: rank <= 3 || isCurrentUser ? r.name : `Student #${rank}`,
        avgScore: r.avgScore,
        testsCount: r.testsCount,
        examType: r.examType,
        isCurrentUser,
      };
    });

    // Extract current user rank
    const currentUserRank = anonymizedRankings.find((r) => r.isCurrentUser) || null;

    // Paginate leaderboard array
    const paginatedLeaderboard = anonymizedRankings.slice(from, from + limit);

    return {
      currentUserRank: currentUserRank ? {
        rank: currentUserRank.rank,
        name: currentUserRank.name,
        avgScore: currentUserRank.avgScore,
        testsCount: currentUserRank.testsCount,
      } : { rank: 0, name: 'You', avgScore: 0.0, testsCount: 0 },
      leaderboard: paginatedLeaderboard.map((item) => ({
        rank: item.rank,
        name: item.name,
        avgScore: item.avgScore,
        testsCount: item.testsCount,
        examType: item.examType,
      })),
    };
  }
}
