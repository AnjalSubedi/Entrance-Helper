import { Controller, Post, Body, Req, UseGuards, Query } from '@nestjs/common';
import { PaymentService } from './payment.service';
import { Public } from '../auth/public.decorator';

@Controller('payment')
export class PaymentController {
  constructor(private readonly paymentService: PaymentService) {}

  @Post('initiate')
  async initiate(@Req() req: any, @Body('bundleType') bundleType: string) {
    // Extract userId from JWT payload set by JwtStrategy validate method
    const userId = req.user.id;
    return this.paymentService.initiatePayment(userId, bundleType);
  }

  @Public()
  @Post('esewa-callback')
  async callback(@Body('data') data: string) {
    return this.paymentService.handleCallback(data);
  }

  @Public()
  @Post('esewa-failure')
  async failure(@Query('uuid') transactionUuid: string) {
    return this.paymentService.handleFailure(transactionUuid);
  }
}
