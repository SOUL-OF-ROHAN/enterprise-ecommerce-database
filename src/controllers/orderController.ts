import { Request, Response } from 'express';
import { OrderService } from '../services/orderService';

export class OrderController {
  public static async placeOrder(req: Request, res: Response): Promise<void> {
    try {
      const { customerId, cartId, shippingAddressId, billingAddressId, couponCode } = req.body;

      if (!customerId || !cartId || !shippingAddressId) {
        res.status(400).json({
          success: false,
          error: 'Missing required checkout fields: customerId, cartId, and shippingAddressId are mandatory.',
        });
        return;
      }

      const order = await OrderService.placeOrder({
        customerId,
        cartId,
        shippingAddressId,
        billingAddressId,
        couponCode,
      });

      res.status(201).json({
        success: true,
        message: 'Order created successfully with inventory reserved and price snapshot preserved.',
        data: order,
      });
    } catch (error: any) {
      console.error('Order placement error:', error);
      res.status(400).json({
        success: false,
        error: error.message || 'Failed to place order',
      });
    }
  }

  public static async processPayment(req: Request, res: Response): Promise<void> {
    try {
      const { orderId } = req.params;
      const { paymentMethod, gatewayProvider, amount, idempotencyKey } = req.body;

      if (!orderId || !paymentMethod || !amount) {
        res.status(400).json({
          success: false,
          error: 'Missing payment fields: orderId, paymentMethod, and amount are required.',
        });
        return;
      }

      const order = await OrderService.processPayment({
        orderId,
        paymentMethod,
        gatewayProvider: gatewayProvider || 'STRIPE_SANDBOX',
        amount: parseFloat(amount),
        idempotencyKey,
      });

      res.status(200).json({
        success: true,
        message: 'Payment captured and order confirmed.',
        data: order,
      });
    } catch (error: any) {
      console.error('Payment processing error:', error);
      res.status(400).json({
        success: false,
        error: error.message || 'Payment processing failed',
      });
    }
  }

  public static async cancelOrder(req: Request, res: Response): Promise<void> {
    try {
      const { orderId } = req.params;
      const { reason, cancelledBy } = req.body;

      if (!orderId || !reason) {
        res.status(400).json({
          success: false,
          error: 'Missing cancellation details: orderId and reason are required.',
        });
        return;
      }

      const order = await OrderService.cancelOrder(orderId, reason, cancelledBy);

      res.status(200).json({
        success: true,
        message: 'Order cancelled successfully and reserved inventory restocked.',
        data: order,
      });
    } catch (error: any) {
      console.error('Order cancellation error:', error);
      res.status(400).json({
        success: false,
        error: error.message || 'Failed to cancel order',
      });
    }
  }

  public static async getCustomerOrders(req: Request, res: Response): Promise<void> {
    try {
      const { customerId } = req.params;
      const orders = await OrderService.getCustomerOrders(customerId);

      res.status(200).json({
        success: true,
        count: orders.length,
        data: orders,
      });
    } catch (error: any) {
      res.status(500).json({
        success: false,
        error: error.message || 'Internal server error',
      });
    }
  }

  public static async getMonthlyReports(req: Request, res: Response): Promise<void> {
    try {
      const reports = await OrderService.getMonthlySalesSummary();
      res.status(200).json({
        success: true,
        data: reports,
      });
    } catch (error: any) {
      res.status(500).json({
        success: false,
        error: error.message || 'Failed to load sales reports',
      });
    }
  }
}
