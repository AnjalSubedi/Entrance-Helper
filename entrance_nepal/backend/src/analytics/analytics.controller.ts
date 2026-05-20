import { Controller, Get, Req } from '@nestjs/common';
import { AnalyticsService } from './analytics.service';

@Controller('analytics')
export class AnalyticsController {
  constructor(private readonly analyticsService: AnalyticsService) {}

  @Get('me')
  async getMyAnalytics(@Req() req: any) {
    const userId = req.user.id;
    return this.analyticsService.getMyAnalytics(userId);
  }
}
