// InputValidatorTests.swift — Unit tests for InputValidator

import Testing
@testable import Agrisense

// MARK: - Email Validation

struct InputValidatorEmailTests {

    @Test func validEmail_basic() throws {
        #expect(throws: Never.self) { try InputValidator.validateEmail("user@example.com") }
    }

    @Test func validEmail_withSubdomain() throws {
        #expect(throws: Never.self) { try InputValidator.validateEmail("user@mail.example.co.in") }
    }

    @Test func validEmail_withPlus() throws {
        #expect(throws: Never.self) { try InputValidator.validateEmail("user+tag@example.com") }
    }

    @Test func invalidEmail_empty() throws {
        #expect(throws: (any Error).self) { try InputValidator.validateEmail("") }
    }

    @Test func invalidEmail_missingAt() throws {
        #expect(throws: (any Error).self) { try InputValidator.validateEmail("userexample.com") }
    }

    @Test func invalidEmail_missingDomain() throws {
        #expect(throws: (any Error).self) { try InputValidator.validateEmail("user@") }
    }

    @Test func invalidEmail_missingTLD() throws {
        #expect(throws: (any Error).self) { try InputValidator.validateEmail("user@example") }
    }

    @Test func invalidEmail_whitespaceOnly() throws {
        #expect(throws: (any Error).self) { try InputValidator.validateEmail("   ") }
    }

    @Test func invalidEmail_doubleAt() throws {
        #expect(throws: (any Error).self) { try InputValidator.validateEmail("user@@example.com") }
    }
}

// MARK: - Password Validation

struct InputValidatorPasswordTests {

    @Test func validPassword_meetAllRequirements() throws {
        #expect(throws: Never.self) { try InputValidator.validatePassword("SecurePass1!") }
    }

    @Test func validPassword_longPassword() throws {
        #expect(throws: Never.self) { try InputValidator.validatePassword("MyVeryLongP@ssword2024") }
    }

    @Test func invalidPassword_empty() throws {
        #expect(throws: (any Error).self) { try InputValidator.validatePassword("") }
    }

    @Test func invalidPassword_tooShort() throws {
        #expect(throws: (any Error).self) { try InputValidator.validatePassword("Sh0rt!") }
    }

    @Test func invalidPassword_tooLong() throws {
        let longPassword = String(repeating: "A1a!", count: 40) // 160 chars
        #expect(throws: (any Error).self) { try InputValidator.validatePassword(longPassword) }
    }

    @Test func invalidPassword_noUppercase() throws {
        #expect(throws: (any Error).self) { try InputValidator.validatePassword("weakpassword1!") }
    }

    @Test func invalidPassword_noSpecialChar() throws {
        // Only uppercase + lowercase + number = 3 but missing special char
        // Actually the rule is >= 3 of 4 categories pass — uppercase + lower + number meets it
        // Let's test a completely missing category that drops below 3
        #expect(throws: (any Error).self) { try InputValidator.validatePassword("alllowercaseonly") }
    }

    @Test func invalidPassword_commonWord() throws {
        #expect(throws: (any Error).self) { try InputValidator.validatePassword("Password123!") }
    }

    @Test func invalidPassword_exactlyNineChars() throws {
        #expect(throws: (any Error).self) { try InputValidator.validatePassword("SecureP1!") }
    }

    @Test func validPassword_exactly10Chars() throws {
        #expect(throws: Never.self) { try InputValidator.validatePassword("SecureP1!x") }
    }
}

// MARK: - Name Validation

struct InputValidatorNameTests {

    @Test func validName_simple() throws {
        #expect(throws: Never.self) { try InputValidator.validateName("John Doe") }
    }

    @Test func validName_singleWord() throws {
        #expect(throws: Never.self) { try InputValidator.validateName("Athar") }
    }

    @Test func validName_withUnicode() throws {
        #expect(throws: Never.self) { try InputValidator.validateName("Aarav Singh") }
    }

    @Test func invalidName_empty() throws {
        #expect(throws: (any Error).self) { try InputValidator.validateName("") }
    }

    @Test func invalidName_tooShort() throws {
        #expect(throws: (any Error).self) { try InputValidator.validateName("A") }
    }

    @Test func invalidName_tooLong() throws {
        let longName = String(repeating: "A", count: 101)
        #expect(throws: (any Error).self) { try InputValidator.validateName(longName) }
    }

    @Test func invalidName_numbersOnly() throws {
        #expect(throws: (any Error).self) { try InputValidator.validateName("12345") }
    }

    @Test func invalidName_whitespaceOnly() throws {
        #expect(throws: (any Error).self) { try InputValidator.validateName("   ") }
    }
}

// MARK: - Phone Number Validation

struct InputValidatorPhoneTests {

    @Test func validPhone_domestic10Digits() throws {
        #expect(throws: Never.self) { try InputValidator.validatePhoneNumber("9876543210") }
    }

    @Test func validPhone_internationalFormat() throws {
        #expect(throws: Never.self) { try InputValidator.validatePhoneNumber("+919876543210") }
    }

    @Test func validPhone_emptyWhenOptional() throws {
        #expect(throws: Never.self) { try InputValidator.validatePhoneNumber("", required: false) }
    }

    @Test func invalidPhone_emptyWhenRequired() throws {
        #expect(throws: (any Error).self) { try InputValidator.validatePhoneNumber("", required: true) }
    }

    @Test func invalidPhone_tooShort() throws {
        #expect(throws: (any Error).self) { try InputValidator.validatePhoneNumber("12345") }
    }

    @Test func invalidPhone_letters() throws {
        #expect(throws: (any Error).self) { try InputValidator.validatePhoneNumber("abcdefghij") }
    }

    @Test func validPhone_with15Digits() throws {
        #expect(throws: Never.self) { try InputValidator.validatePhoneNumber("123456789012345") }
    }
}

// MARK: - Crop Name Validation

struct InputValidatorCropNameTests {

    @Test func validCropName_simple() {
        #expect(InputValidator.validateCropName("Wheat") == true)
    }

    @Test func validCropName_withSpaces() {
        #expect(InputValidator.validateCropName("Long Grain Rice") == true)
    }

    @Test func validCropName_withHyphen() {
        #expect(InputValidator.validateCropName("Sugar-cane") == true)
    }

    @Test func validCropName_withNumbers() {
        #expect(InputValidator.validateCropName("BT Cotton 2") == true)
    }

    @Test func invalidCropName_empty() {
        #expect(InputValidator.validateCropName("") == false)
    }

    @Test func invalidCropName_singleChar() {
        #expect(InputValidator.validateCropName("A") == false)
    }

    @Test func invalidCropName_tooLong() {
        let longName = String(repeating: "A", count: 101)
        #expect(InputValidator.validateCropName(longName) == false)
    }

    @Test func invalidCropName_specialCharacters() {
        #expect(InputValidator.validateCropName("Wheat@Farm!") == false)
    }
}

// MARK: - Price Validation

struct InputValidatorPriceTests {

    @Test func validPrice_normal() throws {
        #expect(throws: Never.self) { try InputValidator.validatePrice(100.0) }
    }

    @Test func validPrice_withCents() throws {
        #expect(throws: Never.self) { try InputValidator.validatePrice(99.99) }
    }

    @Test func validPrice_small() throws {
        #expect(throws: Never.self) { try InputValidator.validatePrice(0.01) }
    }

    @Test func invalidPrice_zero() throws {
        #expect(throws: (any Error).self) { try InputValidator.validatePrice(0.0) }
    }

    @Test func invalidPrice_negative() throws {
        #expect(throws: (any Error).self) { try InputValidator.validatePrice(-10.0) }
    }

    @Test func invalidPrice_exceedsMax() throws {
        #expect(throws: (any Error).self) { try InputValidator.validatePrice(2_000_000_000.0) }
    }
}

// MARK: - Stock Validation

struct InputValidatorStockTests {

    @Test func validStock_zero() throws {
        #expect(throws: Never.self) { try InputValidator.validateStock(0) }
    }

    @Test func validStock_normal() throws {
        #expect(throws: Never.self) { try InputValidator.validateStock(500) }
    }

    @Test func validStock_max() throws {
        #expect(throws: Never.self) { try InputValidator.validateStock(1_000_000) }
    }

    @Test func invalidStock_negative() throws {
        #expect(throws: (any Error).self) { try InputValidator.validateStock(-1) }
    }

    @Test func invalidStock_exceedsMax() throws {
        #expect(throws: (any Error).self) { try InputValidator.validateStock(1_000_001) }
    }
}

// MARK: - Post Content Validation

struct InputValidatorPostTests {

    @Test func validPostTitle() throws {
        #expect(throws: Never.self) { try InputValidator.validatePostTitle("Best irrigation technique for wheat") }
    }

    @Test func invalidPostTitle_tooShort() throws {
        #expect(throws: (any Error).self) { try InputValidator.validatePostTitle("Hi") }
    }

    @Test func validPostContent() throws {
        let content = "This is a valid post content with more than ten characters."
        #expect(throws: Never.self) { try InputValidator.validatePostContent(content) }
    }

    @Test func invalidPostContent_tooShort() throws {
        #expect(throws: (any Error).self) { try InputValidator.validatePostContent("Short") }
    }
}

// MARK: - Helper Methods

struct InputValidatorHelperTests {

    @Test func sanitizeText_removesControlChars() {
        let input = "Hello\u{0001}World"
        let result = InputValidator.sanitizeText(input)
        #expect(!result.contains("\u{0001}"))
    }

    @Test func truncateText_shorterThanMax() {
        let result = InputValidator.truncateText("Hello", maxLength: 10)
        #expect(result == "Hello")
    }

    @Test func truncateText_exactlyMax() {
        let result = InputValidator.truncateText("Hello", maxLength: 5)
        #expect(result == "Hello")
    }

    @Test func truncateText_longerThanMax() {
        let result = InputValidator.truncateText("Hello World", maxLength: 5)
        #expect(result == "Hello")
    }
}
