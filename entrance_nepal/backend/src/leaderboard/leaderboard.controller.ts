import { Controller, Get, Req, Query } from '@nestjs/common';
import { LeaderboardService } from './leaderboard.service';

@Controller('leaderboard')
export class LeaderboardController {
  constructor(private readonly leaderboardService: LeaderboardService) {}

  @Get()
  async getLeaderboard(
    @Req() req: any,
    @Query('type') type?: 'IOE' | 'KU' | 'ALL',
    @Query('period') period?: 'weekly' | 'alltime',
    @Query('page') page?: string,
  ) {
    const userId = req.user.id;
    const pageNum = parseInt(page || '1', 10);
    const filterType = type || 'ALL';
    const filterPeriod = period || 'alltime';

    return this.leaderboardService.getLeaderboard(userId, filterType, filterPeriod, pageNum);
  }
}
