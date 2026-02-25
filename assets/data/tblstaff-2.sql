-- phpMyAdmin SQL Dump
-- version 5.2.2
-- https://www.phpmyadmin.net/
--
-- Host: localhost:3306
-- Generation Time: Oct 23, 2025 at 12:37 PM
-- Server version: 10.6.23-MariaDB-cll-lve
-- PHP Version: 8.4.13

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `kdooapop_svincorp2024`
--

-- --------------------------------------------------------

--
-- Table structure for table `tblstaff`
--

CREATE TABLE `tblstaff` (
  `staffid` int(11) NOT NULL,
  `email` varchar(100) NOT NULL,
  `firstname` varchar(50) NOT NULL,
  `lastname` varchar(50) NOT NULL,
  `facebook` longtext DEFAULT NULL,
  `linkedin` longtext DEFAULT NULL,
  `phonenumber` varchar(30) DEFAULT NULL,
  `skype` varchar(50) DEFAULT NULL,
  `password` varchar(250) NOT NULL,
  `datecreated` datetime NOT NULL,
  `profile_image` varchar(191) DEFAULT NULL,
  `last_ip` varchar(40) DEFAULT NULL,
  `last_login` datetime DEFAULT NULL,
  `last_activity` datetime DEFAULT NULL,
  `last_password_change` datetime DEFAULT NULL,
  `new_pass_key` varchar(32) DEFAULT NULL,
  `new_pass_key_requested` datetime DEFAULT NULL,
  `admin` int(11) NOT NULL DEFAULT 0,
  `role` int(11) DEFAULT NULL,
  `active` int(11) NOT NULL DEFAULT 1,
  `default_language` varchar(40) DEFAULT NULL,
  `direction` varchar(3) DEFAULT NULL,
  `media_path_slug` varchar(191) DEFAULT NULL,
  `is_not_staff` int(11) NOT NULL DEFAULT 0,
  `hourly_rate` decimal(15,2) NOT NULL DEFAULT 0.00,
  `two_factor_auth_enabled` tinyint(1) DEFAULT 0,
  `two_factor_auth_code` varchar(100) DEFAULT NULL,
  `two_factor_auth_code_requested` datetime DEFAULT NULL,
  `email_signature` mediumtext DEFAULT NULL,
  `birthday` date DEFAULT NULL,
  `birthplace` varchar(200) DEFAULT NULL,
  `sex` varchar(15) DEFAULT NULL,
  `marital_status` varchar(25) DEFAULT NULL,
  `nation` varchar(25) DEFAULT NULL,
  `religion` varchar(50) DEFAULT NULL,
  `identification` varchar(100) DEFAULT NULL,
  `days_for_identity` date DEFAULT NULL,
  `home_town` varchar(200) DEFAULT NULL,
  `resident` varchar(200) DEFAULT NULL,
  `current_address` varchar(200) DEFAULT NULL,
  `literacy` varchar(50) DEFAULT NULL,
  `orther_infor` text DEFAULT NULL,
  `job_position` int(11) DEFAULT NULL,
  `workplace` int(11) DEFAULT NULL,
  `place_of_issue` varchar(50) DEFAULT NULL,
  `account_number` varchar(50) DEFAULT NULL,
  `name_account` varchar(50) DEFAULT NULL,
  `issue_bank` varchar(200) DEFAULT NULL,
  `records_received` longtext DEFAULT NULL,
  `Personal_tax_code` varchar(50) DEFAULT NULL,
  `google_auth_secret` mediumtext DEFAULT NULL,
  `team_manage` int(11) DEFAULT 0,
  `staff_identifi` varchar(25) DEFAULT NULL,
  `status_work` varchar(100) DEFAULT NULL,
  `date_update` date DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Dumping data for table `tblstaff`
--

INSERT INTO `tblstaff` (`staffid`, `email`, `firstname`, `lastname`, `facebook`, `linkedin`, `phonenumber`, `skype`, `password`, `datecreated`, `profile_image`, `last_ip`, `last_login`, `last_activity`, `last_password_change`, `new_pass_key`, `new_pass_key_requested`, `admin`, `role`, `active`, `default_language`, `direction`, `media_path_slug`, `is_not_staff`, `hourly_rate`, `two_factor_auth_enabled`, `two_factor_auth_code`, `two_factor_auth_code_requested`, `email_signature`, `birthday`, `birthplace`, `sex`, `marital_status`, `nation`, `religion`, `identification`, `days_for_identity`, `home_town`, `resident`, `current_address`, `literacy`, `orther_infor`, `job_position`, `workplace`, `place_of_issue`, `account_number`, `name_account`, `issue_bank`, `records_received`, `Personal_tax_code`, `google_auth_secret`, `team_manage`, `staff_identifi`, `status_work`, `date_update`) VALUES
(1, 'info@svincorporation.com', 'SV', 'Incorporation', '', '', '', '', '$2a$08$.5t9D8OgYFQMD5r/32GLtOofCfoTSQFljUKUyISxMGtF3AZZ3uv.m', '2024-09-26 06:41:15', 'Sv_Logo.png', '49.36.107.244', '2025-10-23 09:06:56', '2025-10-23 12:37:20', NULL, NULL, NULL, 1, 0, 1, '', '', NULL, 0, 0.00, 0, NULL, NULL, '', NULL, '', '', '', '', '', '', NULL, '', '', '', '', '', 0, 0, '', '', '', '', NULL, '', NULL, 0, '01', '', '2024-09-26'),
(3, 'r', 'Rajkumar', 'Singh', '', '', '', '', '$2a$08$MU5opsCrvkbGoq0QZhT9H.ry.ugQZ2EKxW4Oz1xSAJR2eQTZNhJt6', '2024-09-28 10:21:19', NULL, '114.79.138.181', '2025-10-23 11:55:09', '2025-10-23 12:35:54', NULL, NULL, NULL, 0, 3, 1, '', '', 'rajkumar-singh', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(11, 'anita.bhoir@svincorporation.com', 'Anita', 'Bhoir', '', '', '', '', '$2a$08$b9dzD.qUM98P0zH1IMYQDOCPd4jArqX0yKP08ldC273NUvQw27.qq', '2024-09-28 10:51:50', NULL, '49.36.107.244', '2025-10-23 10:39:56', '2025-10-23 12:25:38', NULL, NULL, NULL, 0, 3, 1, '', '', 'anita-bhoir', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(12, 'pooja.muttur@svincorporation.com', 'Pooja', 'Muttur', '', '', '', '', '$2y$10$MZpPoP9W/8ROhxN6ck1t8O9FwO9LNRD0YfuFp71cH7w/xIKKXmwK2', '2024-09-28 10:53:16', NULL, '49.36.105.186', '2024-09-28 13:11:16', '2024-09-28 13:11:20', NULL, NULL, NULL, 0, 2, 1, '', '', 'pooja-muttur', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(14, 'anupriya.chaudhary@svincorporation.com', 'Anupriya', 'Chaudhary', '', '', '', '', '$2a$08$fIAv1zgrK0eo6lcBcvdFBuXxa/qT8.XlnqQzexL4ntW4EZBIcGSjO', '2024-09-28 11:00:37', NULL, '49.36.107.244', '2025-10-23 10:11:35', '2025-10-23 12:26:28', NULL, NULL, NULL, 0, 3, 1, '', '', 'anupriya-chaudhary', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(15, 'asad.Tole@svincorporation.com', 'Asad', 'Tole', '', '', '', '', '$2a$08$YF8OLXONPa3iJPqeZb/ajeiDEblTJVHHl1ckAnMZlo625.VE0OyFK', '2024-09-28 11:01:47', NULL, '49.36.107.244', '2025-10-23 09:48:03', '2025-10-23 12:25:53', NULL, NULL, NULL, 0, 3, 1, '', '', 'asad-tole', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(17, 'nasir.ansari@svincorporation.com', 'Nasir', 'Ansari', '', '', '', '', '$2a$08$utmv2O8XkTunA34Brp6/Eu6LRpb3yTSQqvwLXpmns97Bwm5/fPvy2', '2024-09-28 11:04:29', NULL, '49.36.107.244', '2025-10-23 10:16:01', '2025-10-23 12:22:22', NULL, NULL, NULL, 0, 3, 1, '', '', 'nasir-ansari', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(18, 'yogini.malkar@svincorporation.com', 'Yogini', 'Malkar', '', '', '', '', '$2a$08$9AkMdLAxk8h8gNwYbBW9v.LmGiCn9B15ir7Szy6L5XYiTaMqP9OAi', '2024-09-28 11:05:48', NULL, '49.36.105.186', '2024-09-28 13:12:02', '2024-09-28 18:11:33', NULL, NULL, NULL, 0, 3, 1, '', '', 'yogini-malkar', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(21, 'divesh.gavand@svincorporation.com', 'Divesh', 'Gavand', '', '', '', '', '$2a$08$GcP9uBEmV5aHKdw3tTBVpeKCt5ec/Mkby3zr3FwTkUIaR1jtfr8zG', '2024-09-28 11:09:07', NULL, '49.36.107.244', '2025-10-23 10:47:39', '2025-10-23 12:05:28', NULL, NULL, NULL, 0, 3, 1, '', '', 'divesh-gavand', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(30, 'Vijaylaxmi.singh@svincorporation.com', 'Vijaylaxmi', 'singh', '', '', '', '', '$2a$08$h0MsRN/w3YjA3tJjL77qOecbBb7fHG6Hyfwcb143l5K4YeRJznI4W', '2024-09-28 12:03:24', NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, 3, 1, '', '', 'vijaylaxmi-singh', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(31, 'Rushikesh.Sagane@svincorporation.com', 'Rushikesh', 'Sagane', '', '', '', '', '$2a$08$HMIkqPv0ZZ0dNbdiLz.a9e0FINPNGpCKeyhDhKtL3T7GXfhAtPYY6', '2024-09-28 12:03:57', NULL, '49.36.107.244', '2025-10-23 10:19:30', '2025-10-23 12:36:59', NULL, '334d73770769015c6cb3b9e4c73f8a88', '2025-04-02 11:59:17', 0, 3, 1, '', '', 'rushikesh-sagane', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(33, 'vikas.mishra@svincorporation.com', 'vikas ', 'Mishra', '', '', '', '', '$2a$08$PZZmXYSW/phbbNAucOjwK.B2wGBF7veMKmaAtVZTAi0EWSK9utbz2', '2024-09-28 12:16:07', NULL, '49.33.231.129', '2025-10-23 10:45:17', '2025-10-23 11:31:00', NULL, NULL, NULL, 0, 3, 1, '', '', 'vikas-mishra', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(36, 'rakesh.khushwaha@svincorporation.com', 'Rakesh', 'Khushwaha', '', '', '', '', '$2a$08$BJMTTZBJyZ3B1hO1kVPjse0ntq1WOhizDPXBYFFI2axAr9fFsQaZm', '2024-09-30 12:17:25', NULL, '114.79.138.181', '2025-10-23 11:26:05', '2025-10-23 11:26:16', NULL, NULL, NULL, 0, 3, 1, '', '', 'rakesh-khushwaha', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(46, 'rahul.Chauhan@svincorporation.com', 'Rahul ', 'Chauhan', '', '', '', '', '$2a$08$OrNVnO1WsB9QqE6XRqeareQxMUBJYXprGCWKq45zvdgkLEk98qjUa', '2024-11-13 15:16:45', NULL, '49.36.107.244', '2025-10-23 10:16:11', '2025-10-23 12:37:10', NULL, NULL, NULL, 0, 3, 1, '', '', 'rahul-chauhan', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(47, 'purnima.mallick@svincorporation.com', 'purnima', 'mallick', '', '', '', '', '$2a$08$LW467LFF93bUM5uyh8M8HuCKLRiJ8RDHxUYcV95F6DtO/78ZXbXQW', '2024-11-13 15:17:15', NULL, '49.36.107.244', '2025-10-23 11:01:28', '2025-10-23 12:23:23', NULL, NULL, NULL, 0, 3, 1, '', '', 'purnima-mallick', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(63, 'arun.datta@svincorporation.com', 'Arun', 'Datta', '', '', '', '', '$2a$08$cP8Xa.qhGhj5YVGLV45nQ.3FKJEMV7mulwjnTVZzZqyHznEJ0rvZ2', '2025-04-15 11:59:59', NULL, '182.48.219.4', '2025-10-10 11:13:08', '2025-10-10 16:17:56', NULL, NULL, NULL, 0, 3, 1, '', '', 'arun-datta', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(71, 'mansi.sati@svincorporation.com', 'Mansi ', 'Sati', '', '', '', '', '$2a$08$kNLYkPGQK/nJkBMTuX/xhOh5HkmBcL5fxP/3FsL9jgyJDRp7LfU4.', '2025-05-07 17:05:51', NULL, '172.225.186.44', '2025-10-23 12:13:58', '2025-10-23 12:36:15', '2025-05-14 10:38:19', NULL, NULL, 0, 3, 1, '', '', 'mansi-sati', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(75, 'avesh.shaikh@svincorporation.com', 'Avesh', 'shaikh', '', '', '', '', '$2a$08$XqgyeKteKS/XcEmXr0vVkuMD30gxeSmM4RPHsxsTJmouGUaeuX9qe', '2025-06-11 12:25:20', NULL, '49.36.107.244', '2025-10-23 10:23:32', '2025-10-23 12:24:41', NULL, NULL, NULL, 0, 3, 1, '', '', 'avesh-shaikh', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(80, 'ajay.pawale@svincorporation.com', 'Ajay', 'pawale', '', '', '', '', '$2a$08$JtE1vnSHHjsZ28TFrZ2hjew6I3.MhH7qJ5NG8242d7TZYD1.Vk5fq', '2025-07-17 10:53:32', NULL, '49.36.107.244', '2025-10-23 10:24:16', '2025-10-23 12:37:20', NULL, NULL, NULL, 0, 3, 1, '', '', 'ajay-pawale', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(87, 'sarfaraz.shaikh@svincorporation.com', 'Sarfaraz', 'Shaikh', '', '', '', '', '$2a$08$n2rtOGWj0cufQUPUjsbrW.6Tea3DnH7e/WgXXWNNg0/WIdZadfBSy', '2025-08-07 12:03:56', NULL, '49.36.107.244', '2025-10-23 10:17:18', '2025-10-23 12:19:01', NULL, 'ea33aa1945b474195c2b9a628f6b05d1', '2025-08-16 10:55:55', 0, 3, 1, '', '', 'sarfaraz-shaikh', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(88, 'nidhi.tiwari@svincorporation.com', 'Nidhi', 'Tiwari', '', '', '', '', '$2a$08$XKMznlO5ktwBkDLRgktXzeE0y/Kl8armtA6f2U8SMI/9DjL0wJIDy', '2025-08-20 13:06:38', NULL, '49.36.107.244', '2025-10-23 10:23:13', '2025-10-23 12:36:45', NULL, NULL, NULL, 0, 3, 1, '', '', 'nidhi-tiwari', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(89, 'pratima.sahu@svincorporation.com', 'Pratima', 'sahu', '', '', '', '', '$2a$08$udtI76qFTF4ei/rBI6GGHutA.kG25OYmtd6OgU/m5rKYj3Yz29F0a', '2025-09-02 13:15:32', NULL, '152.59.29.251', '2025-10-18 10:34:10', '2025-10-18 12:52:45', NULL, NULL, NULL, 0, 3, 1, '', '', 'pratima-sahu', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(90, 'mansi.mali@svincorporation.com', 'Mansi', 'mali', '', '', '', '', '$2a$08$Jwt.RxW9Hy9cKm4N0gfoKeLrvW3lU0ZlOliCyVLkPyCi1azdlAzhu', '2025-09-02 13:16:00', NULL, '49.36.107.244', '2025-10-23 10:37:48', '2025-10-23 12:36:50', NULL, NULL, NULL, 0, 3, 1, '', '', 'mansi-mali', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(91, 'anisha.koli@svincorporation.com', 'Anisha', 'koli', '', '', '', '', '$2a$08$6TU0DMDkbwj9hTYjVK/.jONCy.0pJmFxMm4F2o2AHIopo2FLFq1qS', '2025-09-02 13:16:30', NULL, '49.36.107.244', '2025-10-23 10:22:40', '2025-10-23 12:36:40', NULL, NULL, NULL, 0, 3, 1, '', '', 'anisha-koli', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(92, 'junaid.khan@svincorporation.com', 'Junaid', 'khan', '', '', '', '', '$2a$08$dZoai3Vg8.RYGP0hTixNx..TnXWTnnknY6TmoiEKGNj7PcQviprWa', '2025-09-03 11:16:13', NULL, '42.111.102.36', '2025-10-12 11:38:40', '2025-10-12 11:40:25', NULL, NULL, NULL, 0, 3, 0, '', '', 'junaid-khan', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(93, 'aiman.bushra@svincorporation.com', 'Aiman', 'bushra', '', '', '', '', '$2a$08$cGIy9qBgtNjSahs5hMDZtOHG0jCKl6PHAew3xsCwo./tUrDoZHTKu', '2025-09-04 10:44:43', NULL, '49.36.107.244', '2025-10-23 10:08:08', '2025-10-23 12:22:53', NULL, NULL, NULL, 0, 3, 1, '', '', 'aiman-bushra', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(94, 'ashay.indurkar@svincorporation.com', 'Ashay ', 'indurkar', '', '', '', '', '$2a$08$qx6eYQVXP4JU7mTQbDEx..2cVv1tafJZZysWVZ0kq5wBW4xl.Fj4i', '2025-09-10 17:23:52', NULL, '112.79.70.16', '2025-10-23 10:48:28', '2025-10-23 12:12:13', NULL, NULL, NULL, 0, 3, 1, '', '', 'ashay-indurkar', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(95, 'yash.chhabriya@svincorporation.com', 'Yash', 'chhabriya', '', '', '', '', '$2a$08$6EVrP1Tzc44Uuber3tgVV.ftSm2QyINeIsu9PM0351vVAIx/v6Dvu', '2025-09-12 14:52:05', NULL, '49.36.107.244', '2025-10-23 11:37:58', '2025-10-23 12:27:02', NULL, NULL, NULL, 0, 3, 1, '', '', 'yash-chhabriya', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(97, 'jasmin.mondal@svincorporation.com', 'Jasmin', 'Mondal', '', '', '', '', '$2a$08$ETjNXRLD1Z4WfzezCUI19u4Uwo/Vs3CyeK3ssVIHkOCuAPRVlZpEq', '2025-09-23 12:43:14', NULL, '49.36.111.136', '2025-09-25 12:09:14', '2025-09-25 12:53:48', NULL, NULL, NULL, 0, 3, 1, '', '', 'jasmin-mondal', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL),
(98, 'simran.rajput@svincorporation.com', 'Simran', 'Rajput', '', '', '', '', '$2a$08$Ugyr8Yy4o13mTN6mbvTUs.4Is9VJzfqVa6myG151l4MZZjDYVWoRS', '2025-10-09 10:37:18', NULL, '49.36.107.244', '2025-10-23 10:22:36', '2025-10-23 11:40:20', NULL, NULL, NULL, 0, 3, 1, '', '', 'simran-rajput', 0, 0.00, 0, NULL, NULL, '', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 0, NULL, NULL, NULL);

--
-- Indexes for dumped tables
--

--
-- Indexes for table `tblstaff`
--
ALTER TABLE `tblstaff`
  ADD PRIMARY KEY (`staffid`),
  ADD KEY `firstname` (`firstname`),
  ADD KEY `lastname` (`lastname`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `tblstaff`
--
ALTER TABLE `tblstaff`
  MODIFY `staffid` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=99;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
