import { Injectable, Logger } from '@nestjs/common';
import { Cron, CronExpression } from '@nestjs/schedule';
import { ExamService } from '../exam.service';

@Injectable()
export class ExamCronService {
  private readonly logger = new Logger(ExamCronService.name);

  constructor(private readonly examService: ExamService) {}

  @Cron(CronExpression.EVERY_2_MINUTES)
  async handleAutoSubmit() {
    this.logger.log('Running background expired sessions auto-submission check...');
    try {
      await this.examService.autoSubmitExpiredSessions();
    } catch (e) {
      this.logger.error('Failed executing auto-submission scheduler', e.stack);
    }
  }
}
