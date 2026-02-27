// src/main/java/com/example/ConnectDB/service/StripeService.java
package com.example.ConnectDB.service;

import com.example.ConnectDB.model.Order;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.stripe.Stripe;
import com.stripe.exception.SignatureVerificationException;
import com.stripe.exception.StripeException;
import com.stripe.model.Event;
import com.stripe.model.PaymentIntent;
import com.stripe.model.checkout.Session;
import com.stripe.net.Webhook;
import com.stripe.param.PaymentIntentCreateParams;
import com.stripe.param.checkout.SessionCreateParams;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

@Service
public class StripeService {

    // 🔥 ИСПРАВЛЕНО: дефис вместо точки в имени свойства
    @Value("${stripe.secret.key}")
    private String secretKey;

    @Value("${stripe.webhook.secret}")
    private String webhookSecret;

    private final OrderService orderService;

    // Конструктор с инъекцией зависимостей
    public StripeService(OrderService orderService) {
        this.orderService = orderService;
        Stripe.apiKey = secretKey;
    }

    // 🔥 Для Mobile: PaymentIntent
    public PaymentIntent createPaymentIntent(Long amount, String currency) throws StripeException {
        return PaymentIntent.create(PaymentIntentCreateParams.builder()
                .setAmount(amount)
                .setCurrency(currency)
                .setAutomaticPaymentMethods(
                        PaymentIntentCreateParams.AutomaticPaymentMethods.builder()
                                .setEnabled(true)
                                .build()
                )
                .putMetadata("source", "mobile_app")
                .build());
    }

    // 🔥 Для Web: Checkout Session
    public Session createCheckoutSession(Long amount, String currency,
                                         String successUrl, String cancelUrl) throws StripeException {

        return Session.create(SessionCreateParams.builder()
                .setMode(SessionCreateParams.Mode.PAYMENT)
                .setSuccessUrl(successUrl)
                .setCancelUrl(cancelUrl)
                .addLineItem(SessionCreateParams.LineItem.builder()
                        .setQuantity(1L)
                        .setPriceData(SessionCreateParams.LineItem.PriceData.builder()
                                .setCurrency(currency)
                                .setUnitAmount(amount)
                                .setProductData(SessionCreateParams.LineItem.PriceData.ProductData.builder()
                                        .setName("Order - Crumbl App")
                                        .build())
                                .build())
                        .build())
                .build());
    }

    // 🔥 Метод для отладки: предпросмотр секрета
    public String getWebhookSecretPreview() {
        if (webhookSecret == null) return "NULL";
        if (webhookSecret.length() < 10) return "TOO_SHORT";
        return webhookSecret.substring(0, 10) + "...";
    }

    // 🔥 Обработка webhook — ИСПРАВЛЕННАЯ ВЕРСИЯ
    public void handleWebhook(String payload, String signature)
            throws SignatureVerificationException {

        System.out.println("🔍 [StripeService] Starting webhook processing");

        try {
            Event event = Webhook.constructEvent(payload, signature, webhookSecret);
            System.out.println("✅ Event type: " + event.getType());

            if ("checkout.session.completed".equals(event.getType())) {
                Session session = (Session) event.getData().getObject();
                System.out.println("✅ Session ID: " + session.getId());
                System.out.println("🔍 Metadata: " + session.getMetadata());

                // 🔥 Извлекаем metadata (включая totalAmount)
                String userId = session.getMetadata().get("userId");
                String address = session.getMetadata().get("deliveryAddress");
                String date = session.getMetadata().get("deliveryDate");
                String totalAmount = session.getMetadata().get("totalAmount");  // 🔥 Сумма в центах

                System.out.println("🔍 Parsed: userId=" + userId +
                        ", addr=" + address +
                        ", totalAmount=" + totalAmount);

                if (userId == null || userId.isEmpty()) {
                    System.out.println("❌ userId is empty - cannot create order");
                    return;
                }

                // 🔥 Вызываем метод с 5 параметрами (включая totalAmount)
                Order order = orderService.createOrderFromStripe(
                        userId,
                        address,
                        date,
                        session.getId(),
                        totalAmount  // 🔥 Передаём сумму в центах
                );

                System.out.println("✅ Order created: ID=" + order.getId() +
                        ", totalPrice=" + order.getTotalPrice());

            } else if ("payment_intent.succeeded".equals(event.getType())) {
                PaymentIntent intent = (PaymentIntent) event.getData().getObject();
                System.out.println("✅ Payment succeeded: " + intent.getId());
            }

        } catch (SignatureVerificationException e) {
            System.out.println("❌ Signature verification failed: " + e.getMessage());
            throw e;
        } catch (Exception e) {
            System.out.println("❌ Error in handleWebhook: " + e.getMessage());
            e.printStackTrace();
            throw e;
        }
    }
}