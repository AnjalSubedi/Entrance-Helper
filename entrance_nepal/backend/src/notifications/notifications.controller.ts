import { Controller, Post, Body, Req, UseGuards } from '@nestjs/common';
import { NotificationsService } from './notifications.service';

@Controller('notifications')
export class NotificationsController {
  constructor(private readonly notificationsService: NotificationsService) {}

  @Post('register-token')
  async registerToken(@Req() req: any, @Body('token') token: string) {
    const userId = req.user.sub; // Extracts userId from verified JWT session payload
    return this.notificationsService.registerToken(userId, token);
  }
}
