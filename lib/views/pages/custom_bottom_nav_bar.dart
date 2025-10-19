import 'package:flutter/material.dart';
import 'package:refq_app/views/pages/user_profile_view.dart';
import 'package:refq_app/views/pages/services_page.dart';
import 'package:refq_app/views/pages/location_page.dart';
import 'package:refq_app/views/pages/wallet_page_bookings.dart';
import 'package:refq_app/views/pages/requests_page.dart';

enum NavBarPage { none, services, location, requests, wallet, profile }

class CustomBottomNavBar extends StatelessWidget {
  final String? currentUserId;
  final NavBarPage currentPage;

  const CustomBottomNavBar({
    this.currentUserId,
    required this.currentPage,
    super.key,
  });

  Widget _buildNavItem({
    required IconData icon,
    required NavBarPage page,
    required VoidCallback? onTap,
  }) {
    final isActive = currentPage == page;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          height: 56,
          color: Colors.transparent,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isActive ? Colors.white : Colors.white.withOpacity(0.5),
                size: 24,
              ),
              const SizedBox(height: 4),
              Container(
                height: 3,
                width: 20,
                decoration: BoxDecoration(
                  color: isActive ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF64ADEF),
            Color(0xFFC2EBFF),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
      child: SafeArea(
        top: false,
        child: Container(
          height: 56,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                icon: Icons.home_rounded,
                page: NavBarPage.services,
                onTap: currentUserId != null && currentPage != NavBarPage.services
                    ? () {
                  Navigator.pushReplacement(
                    context,
                    PageRouteBuilder(
                      pageBuilder: (context, animation, secondaryAnimation) =>
                          ServicesPage(currentUserId: currentUserId!),
                      transitionsBuilder:
                          (context, animation, secondaryAnimation, child) {
                        return FadeTransition(
                          opacity: animation,
                          child: child,
                        );
                      },
                      transitionDuration: const Duration(milliseconds: 150),
                    ),
                  );
                }
                    : null,
              ),
              _buildNavItem(
                icon: Icons.assignment_rounded,
                page: NavBarPage.requests,
                onTap: currentUserId != null && currentPage != NavBarPage.requests
                    ? () {
                  Navigator.pushReplacement(
                    context,
                    PageRouteBuilder(
                      pageBuilder: (context, animation, secondaryAnimation) =>
                          RequestsPage(currentUserId: currentUserId!),
                      transitionsBuilder:
                          (context, animation, secondaryAnimation, child) {
                        return FadeTransition(
                          opacity: animation,
                          child: child,
                        );
                      },
                      transitionDuration: const Duration(milliseconds: 150),
                    ),
                  );
                }
                    : null,
              ),
              _buildNavItem(
                icon: Icons.location_on_rounded,
                page: NavBarPage.location,
                onTap: currentUserId != null && currentPage != NavBarPage.location
                    ? () {
                  Navigator.pushReplacement(
                    context,
                    PageRouteBuilder(
                      pageBuilder: (context, animation, secondaryAnimation) =>
                          LocationPage(userId: currentUserId!),
                      transitionsBuilder:
                          (context, animation, secondaryAnimation, child) {
                        return FadeTransition(
                          opacity: animation,
                          child: child,
                        );
                      },
                      transitionDuration: const Duration(milliseconds: 150),
                    ),
                  );
                }
                    : null,
              ),
              _buildNavItem(
                icon: Icons.account_balance_wallet_rounded,
                page: NavBarPage.wallet,
                onTap: currentUserId != null && currentPage != NavBarPage.wallet
                    ? () {
                  Navigator.pushReplacement(
                    context,
                    PageRouteBuilder(
                      pageBuilder: (context, animation, secondaryAnimation) =>
                          WalletPage(userId: currentUserId!),
                      transitionsBuilder:
                          (context, animation, secondaryAnimation, child) {
                        return FadeTransition(
                          opacity: animation,
                          child: child,
                        );
                      },
                      transitionDuration: const Duration(milliseconds: 150),
                    ),
                  );
                }
                    : null,
              ),
              _buildNavItem(
                icon: Icons.person_rounded,
                page: NavBarPage.profile,
                onTap: currentUserId != null && currentPage != NavBarPage.profile
                    ? () {
                  Navigator.pushReplacement(
                    context,
                    PageRouteBuilder(
                      pageBuilder: (context, animation, secondaryAnimation) =>
                          ProfilePage(currentUserId: currentUserId!),
                      transitionsBuilder:
                          (context, animation, secondaryAnimation, child) {
                        return FadeTransition(
                          opacity: animation,
                          child: child,
                        );
                      },
                      transitionDuration: const Duration(milliseconds: 150),
                    ),
                  );
                }
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}