import { Controller, Get, Post, Body, Req, Query, HttpCode, HttpStatus } from '@nestjs/common';
import { WalletService } from './wallet.service';

@Controller('wallet')
export class WalletController {
  constructor(private readonly walletService: WalletService) {}

  @Get('balance')
  async getBalance(@Req() req: any) {
    const userId = req.user.id;
    return this.walletService.getBalance(userId);
  }

  @Get('transactions')
  async getTransactions(
    @Req() req: any,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    const userId = req.user.id;
    const pageNum = parseInt(page || '1', 10);
    const limitNum = parseInt(limit || '10', 10);
    return this.walletService.getTransactions(userId, pageNum, limitNum);
  }

  @Post('deduct')
  @HttpCode(HttpStatus.OK)
  async deductCredit(
    @Req() req: any,
    @Body('examType') examType: 'IOE' | 'KU',
  ) {
    const userId = req.user.id;
    return this.walletService.deductCredit(userId, examType);
  }
}
