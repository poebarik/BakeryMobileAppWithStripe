package com.example.ConnectDB.service;

import com.example.ConnectDB.model.*;
import com.example.ConnectDB.repository.OrderRepository;
import com.example.ConnectDB.repository.OrderItemRepository;
import com.example.ConnectDB.repository.UserRepository;
import com.example.ConnectDB.controller.OrderController.OrderRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Service
@RequiredArgsConstructor
@Transactional
public class OrderService {
    private final OrderRepository orderRepository;
    private final OrderItemRepository orderItemRepository;
    private final CartService cartService;
    private final AuthService userService;
    private final UserRepository userRepository;

    public Order createOrderFromCart(Long userId, OrderRequest request) {
        List<CartItem> cartItems = cartService.getCartItems(userId);

        if (cartItems.isEmpty()) {
            throw new RuntimeException("Cart is empty");
        }

        User user = userService.findById(userId)
                .orElseThrow(() -> new RuntimeException("User not found"));

        Order order = new Order();
        order.setUser(user);
        order.setDeliveryAddress(request.getDeliveryAddress());
        order.setDeliveryDate(LocalDateTime.parse(request.getDeliveryDate()));
        order.setPaymentMethod(request.getPaymentMethod());
        order.setStatus("pending");

        // Calculate total price
        BigDecimal total = cartItems.stream()
                .map(item -> item.getPrice().multiply(BigDecimal.valueOf(item.getQuantity())))
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        order.setTotalPrice(total);

        Order savedOrder = orderRepository.save(order);

        // Create order items from cart items
        for (CartItem cartItem : cartItems) {
            OrderItem orderItem = new OrderItem();
            orderItem.setOrder(savedOrder);
            orderItem.setProduct(cartItem.getProduct());
            orderItem.setCustomCake(cartItem.getCustomCake());
            orderItem.setQuantity(cartItem.getQuantity());
            orderItem.setPrice(cartItem.getPrice());
            orderItemRepository.save(orderItem);
        }

        // Clear cart after order creation
        cartService.clearCart(userId);

        return savedOrder;
    }

    public List<Order> findAll() {
        return orderRepository.findAll();
    }

    public Optional<Order> findById(Long id) {
        return orderRepository.findById(id);
    }

    public List<Order> findByUserId(Long userId) {
        return orderRepository.findByUserIdOrderByCreatedAtDesc(userId);
    }

    public List<Order> findByStatus(String status) {
        return orderRepository.findByStatus(status);
    }

    public Order createOrderFromStripe(
            String userIdStr,
            String deliveryAddress,
            String deliveryDateStr,
            String paymentIntentId,
            String totalAmountCents) {  // 🔥 Добавили параметр: сумма в центах

        Long userId = Long.parseLong(userIdStr);
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new RuntimeException("User not found"));

        LocalDateTime deliveryDate = deliveryDateStr != null
                ? LocalDateTime.parse(deliveryDateStr + "T00:00:00")
                : LocalDateTime.now().plusDays(1);

        // 🔥 Получаем товары из корзины пользователя
        List<CartItem> cartItems = cartService.getCartItems(userId);
        if (cartItems.isEmpty()) {
            throw new RuntimeException("Cart is empty - cannot create order");
        }

        // 🔥 Рассчитываем общую сумму из корзины (или используем переданную)
        BigDecimal totalPrice = BigDecimal.ZERO;
        if (totalAmountCents != null && !totalAmountCents.isEmpty()) {
            // Конвертируем центы → рубли/тенге
            totalPrice = new BigDecimal(totalAmountCents).divide(BigDecimal.valueOf(100));
        } else {
            // Фолбэк: считаем из корзины
            totalPrice = cartItems.stream()
                    .map(item -> item.getPrice().multiply(BigDecimal.valueOf(item.getQuantity())))
                    .reduce(BigDecimal.ZERO, BigDecimal::add);
        }

        // 🔥 Создаём заказ
        Order order = new Order();
        order.setUser(user);
        order.setDeliveryAddress(deliveryAddress);
        order.setDeliveryDate(deliveryDate);
        order.setPaymentMethod("stripe");
        order.setStatus("pending");  // ✅ Stripe уже подтвердил оплату
        order.setPaymentIntentId(paymentIntentId);
        order.setTotalPrice(totalPrice);  // ✅ Устанавливаем сумму!

        Order savedOrder = orderRepository.save(order);

        // 🔥 Создаём order items из cart items (как в createOrderFromCart)
        for (CartItem cartItem : cartItems) {
            OrderItem orderItem = new OrderItem();
            orderItem.setOrder(savedOrder);
            orderItem.setProduct(cartItem.getProduct());
            orderItem.setCustomCake(cartItem.getCustomCake());
            orderItem.setQuantity(cartItem.getQuantity());
            orderItem.setPrice(cartItem.getPrice());
            orderItemRepository.save(orderItem);
        }

        // 🔥 Очищаем корзину после успешного заказа
        cartService.clearCart(userId);

        System.out.println("✅ Order created: ID=" + savedOrder.getId() +
                ", totalPrice=" + savedOrder.getTotalPrice() +
                ", items=" + cartItems.size());

        return savedOrder;
    }

    // 🔥 Перегрузка для обратной совместимости (если где-то вызывается без totalAmount)
    public Order createOrderFromStripe(
            String userIdStr,
            String deliveryAddress,
            String deliveryDateStr,
            String paymentIntentId) {
        return createOrderFromStripe(userIdStr, deliveryAddress, deliveryDateStr, paymentIntentId, "0");
    }

    public Order updateStatus(Long id, String status) {
        return orderRepository.findById(id)
                .map(order -> {
                    order.setStatus(status);
                    return orderRepository.save(order);
                })
                .orElseThrow(() -> new RuntimeException("Order not found"));
    }

    public void delete(Long id) {
        orderRepository.deleteById(id);
    }
}