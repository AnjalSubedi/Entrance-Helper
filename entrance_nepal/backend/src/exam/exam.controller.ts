import { Controller, Get, Post, Body, Req, Query, Param, HttpCode, HttpStatus } from '@nestjs/common';
import { ExamService } from './exam.service';

@Controller('exam')
export class ExamController {
  constructor(private readonly examService: ExamService) {}

  @Get('tests')
  async getTests(
    @Query('examType') examType: 'IOE' | 'KU',
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    const pageNum = parseInt(page || '1', 10);
    const limitNum = parseInt(limit || '10', 10);
    return this.examService.getTests(examType, pageNum, limitNum);
  }

  @Get('tests/:testId/questions')
  async getQuestions(@Param('testId') testId: string) {
    return this.examService.getTestQuestions(testId);
  }

  @Post('sessions/start')
  @HttpCode(HttpStatus.CREATED)
  async startSession(@Req() req: any, @Body('testId') testId: string) {
    const userId = req.user.id;
    return this.examService.startSession(userId, testId);
  }

  @Post('sessions/:sessionId/answer')
  @HttpCode(HttpStatus.OK)
  async saveAnswer(
    @Req() req: any,
    @Param('sessionId') sessionId: string,
    @Body('questionId') questionId: string,
    @Body('selectedIndex') selectedIndex: number | null,
  ) {
    const userId = req.user.id;
    return this.examService.saveAnswer(userId, sessionId, questionId, selectedIndex);
  }

  @Post('sessions/:sessionId/submit')
  @HttpCode(HttpStatus.OK)
  async submitSession(@Req() req: any, @Param('sessionId') sessionId: string) {
    const userId = req.user.id;
    return this.examService.submitSession(userId, sessionId);
  }

  @Get('sessions/:sessionId/results')
  async getSessionResults(@Req() req: any, @Param('sessionId') sessionId: string) {
    const userId = req.user.id;
    return this.examService.getSessionResults(userId, sessionId);
  }

  @Get('sessions/history')
  async getHistory(
    @Req() req: any,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    const userId = req.user.id;
    const pageNum = parseInt(page || '1', 10);
    const limitNum = parseInt(limit || '10', 10);
    return this.examService.getHistory(userId, pageNum, limitNum);
  }
}
