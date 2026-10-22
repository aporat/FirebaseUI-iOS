//
//  Copyright (c) 2019 Google Inc.
//
//  Licensed under the Apache License, Version 2.0 (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//  http://www.apache.org/licenses/LICENSE-2.0
//
//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//  See the License for the specific language governing permissions and
//  limitations under the License.
//

import FirebaseStorage
import Kingfisher
import UIKit

@MainActor
public extension KingfisherWrapper where Base: UIImageView {
  /// Sets the image view's image to an image downloaded from a Firebase Storage reference.
  ///
  /// ```swift
  /// let reference = storageRef.child("images/stars.jpg")
  /// imageView.kf.setImage(with: reference, placeholder: placeholderImage)
  /// ```
  ///
  /// - Parameters:
  ///   - storageReference: A Firebase Storage reference containing an image.
  ///   - maxImageSize: The maximum download size, in bytes. Larger objects fail with an error.
  ///   - placeholder: Shown while the image is loading.
  ///   - options: Kingfisher options, such as `.transition(.fade(0.2))` or `.forceRefresh`.
  ///   - progressBlock: Called with the download progress, on Storage's callback queue.
  ///   - completionHandler: Called on the main queue when the image is set or loading fails.
  /// - Returns: A task that can be cancelled, or `nil` if the image came straight from the cache.
  @discardableResult
  func setImage(with storageReference: StorageReference,
                maxImageSize: Int64 = StorageImageDataProvider.defaultMaxImageSize,
                placeholder: (any Placeholder)? = nil,
                options: KingfisherOptionsInfo? = nil,
                progressBlock: (@Sendable (Progress) -> Void)? = nil,
                completionHandler: (@MainActor @Sendable (Result<RetrieveImageResult, KingfisherError>)
                  -> Void)? = nil) -> DownloadTask? {
    let provider = StorageImageDataProvider(storageReference: storageReference,
                                            maxImageSize: maxImageSize,
                                            progressBlock: progressBlock)
    return setImage(with: provider,
                    placeholder: placeholder,
                    options: options,
                    completionHandler: completionHandler)
  }

  /// Sets the image view's image to an image downloaded from a Firebase Storage reference.
  ///
  /// Same as the variant with a `progressBlock`, so a trailing closure is the completion handler.
  @discardableResult
  func setImage(with storageReference: StorageReference,
                maxImageSize: Int64 = StorageImageDataProvider.defaultMaxImageSize,
                placeholder: (any Placeholder)? = nil,
                options: KingfisherOptionsInfo? = nil,
                completionHandler: (@MainActor @Sendable (Result<RetrieveImageResult, KingfisherError>)
                  -> Void)? = nil) -> DownloadTask? {
    setImage(with: storageReference,
             maxImageSize: maxImageSize,
             placeholder: placeholder,
             options: options,
             progressBlock: nil,
             completionHandler: completionHandler)
  }
}
